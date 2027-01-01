#!/usr/bin/env python3
# Upload a WebP render of each changed PNG per head commit, and point one file-level review comment at it.
# Reads PR_NUMBER, COMMIT_SHA, REPOSITORY, LFS_UPLOAD_KEY and GH_TOKEN from the environment, and PNG paths from argv[1].
import base64
import json
import os
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path

PROXY = "https://volley-lfs-proxy.volcanoem.workers.dev"
SHORT_COMMIT_SHA_LENGTH = 8
COMMENT_MARKER = "<!-- asset-preview -->"
USER_AGENT = "volley-asset-preview"
ERROR_BODY_PREVIEW_LENGTH = 200


@dataclass(frozen=True)
class Environment:
    pull_request_number: str
    commit_sha: str
    repository: str
    lfs_upload_key: str

    @classmethod
    def from_os(cls) -> "Environment":
        return cls(
            pull_request_number=os.environ["PR_NUMBER"],
            commit_sha=os.environ["COMMIT_SHA"],
            repository=os.environ["REPOSITORY"],
            lfs_upload_key=os.environ["LFS_UPLOAD_KEY"],
        )


def preview_key(pull_request_number: str, commit_sha: str, png_path: str) -> str:
    # The folder stays in the key, so two PNGs with one basename do not share an upload.
    webp_path = str(Path(png_path).with_suffix(".webp"))

    return f"pr-previews/{pull_request_number}/{commit_sha[:SHORT_COMMIT_SHA_LENGTH]}/{webp_path}"


def preview_url(key: str) -> str:
    return f"{PROXY}/{urllib.parse.quote(key)}"


def render_webp(png_path: str, webp_path: str) -> None:
    subprocess.run(
        ["cwebp", "-q", "80", "-m", "6", "-mt", png_path, "-o", webp_path, "-quiet"], check=True
    )


def upload(file_path: str, key: str, upload_key: str, content_type: str = "image/webp") -> None:
    credentials = base64.b64encode(f"volley:{upload_key}".encode()).decode()
    request = urllib.request.Request(
        preview_url(key),
        data=Path(file_path).read_bytes(),
        method="PUT",
        headers={
            "Authorization": f"Basic {credentials}",
            "Content-Type": content_type,
            "User-Agent": USER_AGENT,
        },
    )

    with urllib.request.urlopen(request):
        pass


def gh_api(*args: str) -> str:
    return subprocess.run(["gh", "api", *args], check=True, capture_output=True, text=True).stdout


def fetch_review_comments(environment: Environment) -> list[dict]:
    pages = gh_api(
        "--paginate",
        "--slurp",
        f"repos/{environment.repository}/pulls/{environment.pull_request_number}/comments",
    )

    return [comment for page in json.loads(pages) for comment in page]


def existing_comment_id(review_comments: list[dict], png_path: str) -> int | None:
    for comment in review_comments:
        if comment["path"] == png_path and COMMENT_MARKER in comment["body"]:
            return comment["id"]

    return None


def post_comment(
    environment: Environment, review_comments: list[dict], png_path: str, body: str
) -> None:
    comment_id = existing_comment_id(review_comments, png_path)

    if comment_id is not None:
        gh_api(
            f"repos/{environment.repository}/pulls/comments/{comment_id}",
            "-X",
            "PATCH",
            "-f",
            f"body={body}",
        )

        return

    gh_api(
        f"repos/{environment.repository}/pulls/{environment.pull_request_number}/comments",
        "-f",
        f"commit_id={environment.commit_sha}",
        "-f",
        f"path={png_path}",
        "-f",
        f"body={body}",
        "-F",
        "subject_type=file",
    )


def preview_one(
    png_path: str, environment: Environment, review_comments: list[dict], work_dir: str
) -> None:
    key = preview_key(environment.pull_request_number, environment.commit_sha, png_path)
    webp_path = str(Path(work_dir) / "preview.webp")

    render_webp(png_path, webp_path)
    upload(webp_path, key, environment.lfs_upload_key)

    body = f"{COMMENT_MARKER}\n**`{png_path}`**\n![{Path(png_path).stem}]({preview_url(key)})"
    post_comment(environment, review_comments, png_path, body)


def main() -> int:
    environment = Environment.from_os()
    png_paths = Path(sys.argv[1]).read_text().splitlines()
    review_comments = fetch_review_comments(environment)
    failures = 0

    with tempfile.TemporaryDirectory() as work_dir:
        for png_path in png_paths:
            try:
                preview_one(png_path, environment, review_comments, work_dir)
            except urllib.error.HTTPError as error:
                failures += 1
                body = error.read().decode(errors="replace")[:ERROR_BODY_PREVIEW_LENGTH]
                print(f"preview failed for {png_path!r}: {error} {body!r}", file=sys.stderr)
            except subprocess.CalledProcessError as error:
                failures += 1
                print(f"preview failed for {png_path!r}: {error.stderr}", file=sys.stderr)
            except OSError as error:
                failures += 1
                print(f"preview failed for {png_path!r}: {type(error).__name__}", file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
