#!/usr/bin/env bash
set -euo pipefail
json="$(curl --fail --silent --show-error --location 'https://api.github.com/repos/openobserve/openobserve/releases?per_page=100')"
version="$(jq -r '[.[] | select(.draft == false and .prerelease == false) | .tag_name | select(test("^v?[0-9]+\\.[0-9]+\\.[0-9]+$"))][0] // empty' <<<"$json")"
if [[ -z "$version" ]]; then echo "No final stable OpenObserve release found." >&2; exit 1; fi
printf '%s\n' "$version" | sed 's/^v//'
