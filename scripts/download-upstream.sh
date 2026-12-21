#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 VERSION amd64|arm64" >&2
  exit 2
fi

version="$1"
arch="$2"

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "Refusing non-final version: $version" >&2
  exit 2
}
[[ "$arch" == amd64 || "$arch" == arm64 ]] || {
  echo "Unsupported architecture: $arch" >&2
  exit 2
}

# This is the official OSS artifact naming scheme used by upstream downloadO2.sh.
archive="openobserve-v$version-linux-$arch.tar.gz"
url="https://downloads.openobserve.ai/releases/openobserve/v$version/$archive"

# The Downloads page exposes SHA256 through an interactive control. We have
# not yet verified a stable machine-readable OSS checksum source. Do not
# download/extract/execute a binary until that publisher checksum is obtained.
echo "Refusing to download $url: official machine-readable OSS SHA256 retrieval is not implemented yet." >&2
echo "Resolve the checksum from https://openobserve.ai/downloads/ and implement its official source before enabling builds." >&2
exit 3
