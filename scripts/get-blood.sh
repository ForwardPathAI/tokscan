#!/usr/bin/env bash
# Download the pinned Blood compiler into a folder and check its SHA-256.
#   scripts/get-blood.sh .blood && export PATH="$PWD/.blood:$PATH"
# On Windows the compiler is in DIR/bin.
# To upgrade: change `toolchain` in package.blood, then VERSION and the sums here
# (from SHA256SUMS.txt in the Blood release).
set -euo pipefail

VERSION=0.0.25
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) file=macos-arm64.tar.gz sum=d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566 ;;
  Linux-x86_64) file=linux-x86_64.tar.gz sum=0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84 ;;
  Linux-aarch64) file=linux-arm64.tar.gz sum=68a0dd09f4386ee8a39c4120857e015fc94afa1830ca98341bb7a0fb294b2249 ;;
  MINGW*-x86_64 | MSYS*-x86_64) file=windows-x86_64.zip sum=5a1b0c39c73243f5371d05e60f9f9880255f1d8e3b5069a86c4c77f4bf81b914 ;;
  *) echo "get-blood: no Blood compiler for $(uname -sm)" >&2; exit 1 ;;
esac

dir=${1:?usage: get-blood.sh DIR}
mkdir -p "$dir"
archive="$dir/blood-$VERSION-$file"
curl -fsSL "https://github.com/anomalyco/blood/releases/download/v$VERSION/blood-$VERSION-$file" -o "$archive"
got=$( (sha256sum "$archive" 2>/dev/null || shasum -a 256 "$archive") | cut -d' ' -f1)
if [ "$got" != "$sum" ]; then
  rm -f "$archive"
  echo "get-blood: checksum mismatch for $file" >&2
  exit 1
fi
case "$file" in
  *.zip) unzip -qo "$archive" -d "$dir" ;;
  *) tar -xzf "$archive" -C "$dir" ;;
esac
rm -f "$archive"
echo "Blood $VERSION in $dir"
