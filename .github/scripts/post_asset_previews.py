#!/usr/bin/env python3
# Render each changed PNG to a WebP and upload it under a key unique to the head commit.
# Each PNG keeps one file-level review comment, which points at that upload.
# A fresh key per commit gives the comment a fresh image URL, so GitHub's image proxy cannot serve a stale render.
# Re-running on the same commit overwrites the same keys and PATCHes the same comments.
# Reads PR, SHA, REPO, LFS_UPLOAD_KEY and GH_TOKEN from the environment, and the changed PNG paths from argv[1].
import base64
import json
import os
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
from pathlib import Path

PROXY = "https://volley-lfs-proxy.volcanoem.workers.dev"
SHORT_SHA_LENGTH = 8


def preview_key(pr: str, sha: str, png_path: str) -> str:
    # The folder stays in the key, so two PNGs with one basename do not share an upload.
    webp_path = str(Path(png_path).with_suffix(".webp"))

    return f"pr-previews/{pr}/{sha[:SHORT_SHA_LENGTH]}/{webp_path}"


def preview_url(key: str) -> str:
    return f"{PROXY}/{urllib.parse.quote(key)}"


def render_webp(png_path: str, webp_path: str) -> None:
    subprocess.run(["cwebp", "-q", "80", "-m", "6", "-mt", png_path, "-o", webp_path, "-quiet"], check=True)


def upload(webp_path: str, key: str, upload_key: str) -> None:
    credentials = base64.b64encode(f"volley:{upload_key}".encode()).decode()
    request = urllib.request.Request(
        preview_url(key),
        data=Path(webp_path).read_bytes(),
        method="PUT",
        headers={"Authorization": f"Basic {credentials}", "Content-Type": "image/webp"},
    )

    with urllib.request.urlopen(request):
        pass


def gh_api(*args: str) -> str:
    return subprocess.run(["gh", "api", *args], check=True, capture_output=True, text=True).stdout


def existing_comment_id(repo: str, pr: str, png_path: str) -> str | None:
    lines = gh_api("--paginate", f"repos/{repo}/pulls/{pr}/comments", "--jq", r'.[] | "\(.id)\t\(.path)"')

    for line in lines.splitlines():
        comment_id, path = line.split("\t", 1)

        if path == png_path:
            return comment_id

    return None


def post_comment(repo: str, pr: str, sha: str, png_path: str, body: str) -> None:
    comment_id = existing_comment_id(repo, pr, png_path)

    if comment_id is not None:
        gh_api(f"repos/{repo}/pulls/comments/{comment_id}", "-X", "PATCH", "-F", f"body={body}")

        return

    gh_api(
        f"repos/{repo}/pulls/{pr}/comments",
        "-F", f"commit_id={sha}",
        "-F", f"path={png_path}",
        "-F", f"body={body}",
        "-F", "subject_type=file",
    )


def preview_one(png_path: str, env: dict[str, str], work_dir: str) -> None:
    key = preview_key(env["PR"], env["SHA"], png_path)
    webp_path = str(Path(work_dir) / "preview.webp")

    render_webp(png_path, webp_path)
    upload(webp_path, key, env["LFS_UPLOAD_KEY"])

    body = f"**`{png_path}`**\n![{Path(png_path).stem}]({preview_url(key)})"
    post_comment(env["REPO"], env["PR"], env["SHA"], png_path, body)


def main() -> int:
    env = {name: os.environ[name] for name in ("PR", "SHA", "REPO", "LFS_UPLOAD_KEY")}
    png_paths = Path(sys.argv[1]).read_text().splitlines()
    failures = 0

    with tempfile.TemporaryDirectory() as work_dir:
        for png_path in png_paths:
            try:
                preview_one(png_path, env, work_dir)
            except (subprocess.CalledProcessError, OSError) as error:
                failures += 1
                print(f"preview failed for {png_path}: {type(error).__name__}", file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
