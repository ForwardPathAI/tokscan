#!/usr/bin/env bash
# Build release binaries into dist/.
#   scripts/build.sh                  # every target this machine can build
#   scripts/build.sh darwin-x64       # one target
# Blood links with the host's own system libraries, so each OS builds its own binary. An Apple
# Silicon Mac builds both Mac binaries.
# Env: TOKSCAN_VERSION (default 0.0.0-dev), TOKSCAN_POSTHOG_KEY (baked in).
set -euo pipefail
cd "$(dirname "$0")/.."

version=${TOKSCAN_VERSION:-0.0.0-dev}
version=${version#v}
key=${TOKSCAN_POSTHOG_KEY:-}
[[ "$version" =~ ^[0-9A-Za-z.+-]+$ ]] || { echo "build: bad TOKSCAN_VERSION" >&2; exit 1; }
[[ "$key" =~ ^[0-9A-Za-z_-]*$ ]] || { echo "build: bad TOKSCAN_POSTHOG_KEY" >&2; exit 1; }
[ -n "$key" ] || echo "warn: TOKSCAN_POSTHOG_KEY not set; binaries will need \`tokscan config posthogKey\`" >&2

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) targets="darwin-arm64 darwin-x64" ;;
  Linux-x86_64) targets=linux-x64 ;;
  Linux-aarch64) targets=linux-arm64 ;;
  MINGW*-x86_64 | MSYS*-x86_64) targets=windows-x64 ;;
  *) echo "build: unsupported machine $(uname -sm)" >&2; exit 1 ;;
esac
[ $# -eq 0 ] || targets="$*"

# Run on older CPUs and the oldest macOS Blood supports. Blood's defaults need AVX2 and macOS 15.
export BLOOD_CPU=generic MACOSX_DEPLOYMENT_TARGET=14.4

mkdir -p dist
out=$(pwd -W 2>/dev/null || pwd)/dist
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R package.blood package.lock src "$work/"
(cd "$work" && blood pkg fetch)

for t in $targets; do
  asset=tokscan-$t
  flags=()
  case "$t" in
    darwin-x64) flags=(--target x86_64-apple-darwin) ;;
    # Static, so it runs on any distro whatever its libc. Needs clang, lld and musl-dev.
    linux-x64) flags=(--target x86_64-unknown-linux-musl) ;;
    linux-arm64) flags=(--target aarch64-unknown-linux-musl) ;;
    windows-x64) asset=$asset.exe ;;
  esac
  # Bake the values into the copy, never the working tree.
  cat > "$work/src/build_info.blood" <<EOF
namespace tokscan

pub const VERSION: str = "$version"
pub const BUILD_KEY: str = "$key"
pub const ASSET: str = "$asset"
EOF
  (cd "$work" && blood build --release ${flags[@]+"${flags[@]}"} -o "$out/$asset")
  echo "built dist/$asset"
done
