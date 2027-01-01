#!/usr/bin/env bash
# Rejects staged (or diff-listed) source art files, and binary files over the size limit.
# Called by the lefthook pre-commit command and the CI workflow.

set -euo pipefail

THRESHOLD_KB=500
THRESHOLD_BYTES=$(( THRESHOLD_KB * 1024 ))

mode="staged"
base_reference=""

if [[ "${1:-}" == "--diff" ]]; then
    mode="diff"
    base_reference="${2:?'--diff requires a base ref'}"
fi

get_files() {
    # -z keeps git from quoting a non-ASCII name, which would hide its extension.
    if [[ "$mode" == "staged" ]]; then
        git diff --cached --name-only -z --diff-filter=d
    else
        git diff --name-only -z --diff-filter=d "${base_reference}...HEAD"
    fi
}

is_source_art() {
    local lowercase_path
    lowercase_path=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')

    case "$lowercase_path" in
        *.psd | *.psb | *.ase | *.aseprite | *.kra | *.clip | *.procreate | *.xcf) return 0 ;;
    esac

    return 1
}

is_lfs_pointer() {
    local file="$1"
    local blob_reference first_line

    if [[ "$mode" == "staged" ]]; then
        blob_reference=":${file}"
    else
        blob_reference="HEAD:${file}"
    fi
    first_line=$(git show "${blob_reference}" 2>/dev/null | head -1 || true)
    [[ "$first_line" == "version https://git-lfs.github.com/spec/v1" ]]
}

get_size() {
    local file="$1"

    if [[ "$mode" == "staged" ]]; then
        git cat-file -s ":${file}" 2>/dev/null || printf 0
    else
        git cat-file -s "HEAD:${file}" 2>/dev/null || printf 0
    fi
}

found_source_art=0
found_large_file=0

file_list=$(mktemp)
trap 'rm -f "$file_list"' EXIT
# A process substitution would drop a failing git diff and pass the check.
get_files > "$file_list"

while IFS= read -r -d '' file; do
    [[ -z "$file" ]] && continue

    case "$file" in
        *.import)  continue ;;
        addons/*)  continue ;;
    esac

    # Runs before the pointer skip, since source art in LFS is rejected too.
    if is_source_art "$file"; then
        printf 'error: %s is a source art file\n' "$file" >&2
        found_source_art=1
        continue
    fi

    if is_lfs_pointer "$file"; then
        continue
    fi

    size=$(get_size "$file")

    if (( size > THRESHOLD_BYTES )); then
        size_kb=$(( size / 1024 ))
        printf 'error: %s is %dKB, exceeds %dKB limit\n' "$file" "$size_kb" "$THRESHOLD_KB" >&2
        found_large_file=1
    fi
done < "$file_list"

if (( found_source_art )); then
    printf '\nSource art stays out of the repo and goes on Proton Drive.\n' >&2
    printf 'See "Source files" in docs/process/art/tech-pipeline.md.\n' >&2
fi

if (( found_large_file )); then
    printf '\nLarge binaries must be tracked via Git LFS, not committed directly.\n' >&2
    printf 'Run: git lfs track <pattern>\n' >&2
fi

if (( found_source_art || found_large_file )); then
    exit 1
fi
