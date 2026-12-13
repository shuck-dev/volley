#!/usr/bin/env bash
# Validate that the commit message carries a DCO `Signed-off-by:` trailer (commit with -s).

set -euo pipefail

message_file="${1:?usage: check_commit_msg.sh <commit-msg-file>}"
[[ -f "$message_file" ]] || { echo "check_commit_msg: file not found: $message_file" >&2; exit 1; }

# Strip comment lines (lines starting with #) before counting and parsing.
message_body=$(grep -v '^#' "$message_file" || true)
[[ -z "$message_body" ]] && exit 0

subject=$(printf '%s\n' "$message_body" | head -n 1)

# Skip merge / revert / fixup / squash.
case "$subject" in
  "Merge "*|"Revert "*|"fixup! "*|"squash! "*|"amend! "*)
    exit 0
    ;;
esac

errors=()

# Signed-off-by trailer required (DCO). Catch a missing -s here, before CI rejects it.
if ! printf '%s\n' "$message_body" | grep -qiE '^Signed-off-by: .+ <.+@.+>'; then
  errors+=("missing Signed-off-by trailer; commit with -s (DCO requires it on every commit)")
fi

if (( ${#errors[@]} > 0 )); then
  echo >&2
  echo "commit-msg: rejected by Volley commit-format rule" >&2
  echo "  subject: ${subject}" >&2

  for error in "${errors[@]}"; do
    echo "  - ${error}" >&2
  done
  echo >&2

  exit 1
fi

exit 0
