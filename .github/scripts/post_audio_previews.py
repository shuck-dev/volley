#!/usr/bin/env python3
# Upload each changed sound with a waveform per head commit, and keep one table of them in a PR comment.
# Reads the environment post_asset_previews.py reads, and audio paths from argv[1].
import json
import re
import subprocess
import sys
import tempfile
import urllib.error
from dataclasses import dataclass
from itertools import groupby
from pathlib import Path

from post_asset_previews import (
    ERROR_BODY_PREVIEW_LENGTH,
    SHORT_COMMIT_SHA_LENGTH,
    Environment,
    gh_api,
    preview_url,
    upload,
)

COMMENT_MARKER = "<!-- audio-preview -->"
COMMENT_AUTHOR = "github-actions[bot]"
WAVEFORM_SIZE = "360x48"
WAVEFORM_COLOUR = "0x3b82f6"
CONTENT_TYPES = {".wav": "audio/wav", ".ogg": "audio/ogg", ".mp3": "audio/mpeg", ".flac": "audio/flac"}
SUBPROCESS_TIMEOUT_SECONDS = 60
FAILURE_ROW_LENGTH = 80
PEAK_PATTERN = re.compile(r"max_volume: (-?\d+(?:\.\d+)?) dB")


@dataclass(frozen=True)
class AudioPreview:
    path: str
    audio_url: str
    waveform_url: str
    duration_seconds: float
    peak_decibels: float


@dataclass(frozen=True)
class FailedPreview:
    path: str
    reason: str


def audio_key(pull_request_number: str, commit_sha: str, audio_path: str) -> str:
    return f"pr-previews/{pull_request_number}/{commit_sha[:SHORT_COMMIT_SHA_LENGTH]}/{audio_path}"


def waveform_key(pull_request_number: str, commit_sha: str, audio_path: str) -> str:
    return audio_key(pull_request_number, commit_sha, audio_path) + ".waveform.png"


def probe_duration_seconds(audio_path: str) -> float:
    probe = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", audio_path],
        check=True, capture_output=True, text=True, timeout=SUBPROCESS_TIMEOUT_SECONDS,
    )

    return float(probe.stdout)


def measure_peak_decibels(audio_path: str) -> float:
    detect = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", audio_path, "-af", "volumedetect", "-f", "null", "-"],
        check=True, capture_output=True, text=True, timeout=SUBPROCESS_TIMEOUT_SECONDS,
    )
    match = PEAK_PATTERN.search(detect.stderr)

    if match is None:
        raise ValueError(f"no peak level reported for {audio_path}")

    return float(match.group(1))


def render_waveform(audio_path: str, waveform_path: str) -> None:
    subprocess.run(
        [
            "ffmpeg", "-hide_banner", "-nostats", "-y", "-i", audio_path,
            "-filter_complex", f"showwavespic=s={WAVEFORM_SIZE}:colors={WAVEFORM_COLOUR}:scale=sqrt",
            "-frames:v", "1", waveform_path,
        ],
        check=True, capture_output=True, text=True, timeout=SUBPROCESS_TIMEOUT_SECONDS,
    )


def failed_row(failed: FailedPreview) -> str:
    return f"| `{Path(failed.path).name}` | not previewed: {failed.reason} | | |"


def table_row(preview: AudioPreview | FailedPreview) -> str:
    if isinstance(preview, FailedPreview):
        return failed_row(preview)

    name = Path(preview.path).name
    waveform = f"[![{name}]({preview.waveform_url})]({preview.audio_url})"

    return f"| [`{name}`]({preview.audio_url}) | {waveform} | {preview.duration_seconds:.2f} s | {preview.peak_decibels:.1f} dB |"


def folder_of(preview: AudioPreview | FailedPreview) -> str:
    return str(Path(preview.path).parent)


def build_comment(previews: list[AudioPreview | FailedPreview]) -> str:
    lines = [COMMENT_MARKER, "### Audio previews", "Click a waveform or a name to play the sound."]

    for folder, folder_previews in groupby(sorted(previews, key=lambda preview: preview.path), key=folder_of):
        lines += ["", f"**`{folder}/`**", "", "| Sound | Waveform | Length | Peak |", "|---|---|---|---|"]
        lines += [table_row(preview) for preview in folder_previews]

    return "\n".join(lines)


def existing_comment_id(issue_comments: list[dict]) -> int | None:
    for comment in issue_comments:
        if COMMENT_MARKER in comment["body"] and comment["user"]["login"] == COMMENT_AUTHOR:
            return comment["id"]

    return None


def fetch_issue_comments(environment: Environment) -> list[dict]:
    pages = gh_api("--paginate", "--slurp", f"repos/{environment.repository}/issues/{environment.pull_request_number}/comments")

    return [comment for page in json.loads(pages) for comment in page]


def post_comment(environment: Environment, body: str) -> None:
    comment_id = existing_comment_id(fetch_issue_comments(environment))

    if comment_id is not None:
        gh_api(f"repos/{environment.repository}/issues/comments/{comment_id}", "-X", "PATCH", "-f", f"body={body}")

        return

    gh_api(f"repos/{environment.repository}/issues/{environment.pull_request_number}/comments", "-f", f"body={body}")


def preview_one(audio_path: str, environment: Environment, work_dir: str) -> AudioPreview:
    pull_request_number, commit_sha = environment.pull_request_number, environment.commit_sha
    audio_upload_key = audio_key(pull_request_number, commit_sha, audio_path)
    waveform_upload_key = waveform_key(pull_request_number, commit_sha, audio_path)
    waveform_path = str(Path(work_dir) / "waveform.png")
    duration_seconds = probe_duration_seconds(audio_path)
    peak_decibels = measure_peak_decibels(audio_path)

    render_waveform(audio_path, waveform_path)
    upload(audio_path, audio_upload_key, environment.lfs_upload_key, CONTENT_TYPES[Path(audio_path).suffix.lower()])
    upload(waveform_path, waveform_upload_key, environment.lfs_upload_key, "image/png")

    return AudioPreview(
        path=audio_path,
        audio_url=preview_url(audio_upload_key),
        waveform_url=preview_url(waveform_upload_key),
        duration_seconds=duration_seconds,
        peak_decibels=peak_decibels,
    )


def describe_failure(error: Exception) -> str:
    if isinstance(error, urllib.error.HTTPError):
        return f"{error} {error.read().decode(errors='replace')[:ERROR_BODY_PREVIEW_LENGTH]!r}"

    if isinstance(error, subprocess.CalledProcessError):
        return error.stderr[-ERROR_BODY_PREVIEW_LENGTH:]

    return f"{type(error).__name__}: {error}"


def failure_reason(error: Exception) -> str:
    lines = describe_failure(error).strip().splitlines()
    last_line = lines[-1] if lines else type(error).__name__

    return last_line.replace("|", "/")[:FAILURE_ROW_LENGTH]


def main() -> int:
    environment = Environment.from_os()
    audio_paths = Path(sys.argv[1]).read_text().splitlines()
    previews = []
    failures = 0

    with tempfile.TemporaryDirectory() as work_dir:
        for audio_path in audio_paths:
            try:
                previews.append(preview_one(audio_path, environment, work_dir))
            except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
                failures += 1
                previews.append(FailedPreview(audio_path, failure_reason(error)))
                print(f"preview failed for {audio_path!r}: {describe_failure(error)}", file=sys.stderr)

    if previews:
        try:
            post_comment(environment, build_comment(previews))
        except subprocess.SubprocessError as error:
            failures += 1
            print(f"comment failed: {describe_failure(error)}", file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
