#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 ]]; then echo "Usage: $0 VERSION amd64|arm64" >&2; exit 2; fi
version="$1"; arch="$2"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Refusing non-final version: $version" >&2; exit 2; }
[[ "$arch" == amd64 || "$arch" == arm64 ]] || { echo "Unsupported architecture: $arch" >&2; exit 2; }
# The upstream OSS checksum is currently exposed through the interactive
# Downloads page, but a stable machine-readable OSS checksum endpoint has not
# yet been verified. Never substitute a locally calculated digest or a
# user-maintained value for the publisher's checksum.
echo "No verified machine-readable OpenObserve OSS SHA256 source is configured; refusing to download." >&2
echo "Resolve the official checksum from https://openobserve.ai/downloads/ before enabling this build." >&2
exit 3
base="https://downloads.openobserve.ai/releases/openobserve/v$version"
archive="openobserve-v$version-linux-$arch.tar.gz"
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
curl --fail --silent --show-error --location --retry 3 "$base/$archive" -o "$workdir/$archive"
printf '%s  %s\n' "$expected" "$workdir/$archive" | sha256sum --check --status || { echo "SHA256 mismatch; refusing to extract." >&2; exit 4; }
tar -tzf "$workdir/$archive" | grep -Eq '(^|/)openobserve$' || { echo "Archive does not contain openobserve." >&2; exit 5; }
tar -xzf "$workdir/$archive" -C "$workdir"
binary="$(find "$workdir" -type f -name openobserve -print -quit)"
[[ -n "$binary" ]] || { echo "openobserve binary not found." >&2; exit 6; }
mkdir -p "build/$arch"
install -m 0755 "$binary" "build/$arch/openobserve"
file "build/$arch/openobserve"
case "$arch" in
  amd64) readelf -h "build/$arch/openobserve" | grep -Eq "Machine:.*(X86-64|Advanced Micro Devices)" ;;
  arm64) readelf -h "build/$arch/openobserve" | grep -Eq "Machine:.*AArch64" ;;
esac
