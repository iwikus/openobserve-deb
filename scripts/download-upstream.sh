#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 VERSION amd64|arm64" >&2
  exit 2
fi

version="$1"
arch="$2"

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Only final versions are supported: $version" >&2
  exit 2
}
[[ "$arch" == amd64 || "$arch" == arm64 ]] || {
  echo "Unsupported architecture: $arch" >&2
  exit 2
}

archive="openobserve-v$version-linux-$arch.tar.gz"
url="https://downloads.openobserve.ai/releases/openobserve/v$version/$archive"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

curl --fail --location --silent --show-error --retry 3 "$url" -o "$workdir/$archive"

# Check the archive before extracting it.
tar -tzf "$workdir/$archive" | grep -Eq '(^|/)openobserve$' || {
  echo "Invalid OpenObserve archive: binary not found." >&2
  exit 3
}
tar -xzf "$workdir/$archive" -C "$workdir"
binary="$(find "$workdir" -type f -name openobserve -print -quit)"
[[ -n "$binary" ]] || { echo "openobserve binary not found." >&2; exit 4; }

case "$arch" in
  amd64) readelf -h "$binary" | grep -Eq 'Machine:.*(X86-64|Advanced Micro Devices)' ;;
  arm64) readelf -h "$binary" | grep -Eq 'Machine:.*AArch64' ;;
esac

mkdir -p "build/$arch"
install -m 0755 "$binary" "build/$arch/openobserve"
