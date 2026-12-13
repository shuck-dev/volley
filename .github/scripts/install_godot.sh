#!/usr/bin/env bash
# Installs the official Godot Linux editor for one release tag, checked against that release's SHA512-SUMS.
# Run it as install_godot.sh 4.8-stable.

set -euo pipefail

release="${1:?usage: install_godot.sh <release tag, for example 4.8-stable>}"

if ! [[ "$release" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?-stable$ ]]; then
	echo "unexpected Godot release tag: $release" >&2

	exit 1
fi

base_url="https://github.com/godotengine/godot/releases/download/${release}"
binary="Godot_v${release}_linux.x86_64"
install_directory="${INSTALL_DIRECTORY:-/usr/local/bin}"

download_directory=$(mktemp -d)
cd "$download_directory"

curl -sSfL -o "${binary}.zip" "${base_url}/${binary}.zip"
curl -sSfL -o SHA512-SUMS.txt "${base_url}/SHA512-SUMS.txt"

# The sums come from the same release as the binary, so they catch corruption, not tampering.
# That is acceptable for a monthly check that runs with a read-only token.
# A tag with no matching line leaves sha512sum nothing to check, which fails.
grep -F "  ${binary}.zip" SHA512-SUMS.txt | sha512sum -c -

unzip -q "${binary}.zip"
chmod +x "$binary"
sudo mv "$binary" "${install_directory}/godot"
echo "Installed Godot ${release} to ${install_directory}/godot"
