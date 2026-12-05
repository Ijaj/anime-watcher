#!/usr/bin/env bash
# Usage: scripts/check_version.sh <tag>
#
# Exit 0 if <tag>, minus a leading "v" and a trailing "-rcN", equals the
# version in pubspec.yaml (the part before "+"). Otherwise print the mismatch
# to stderr and exit 1. Exit 2 on bad usage.
#
#   check_version.sh v0.1.0        # pubspec 0.1.0+1 -> ok
#   check_version.sh v0.1.0-rc1    # pubspec 0.1.0+1 -> ok
#   check_version.sh v0.1.1        # pubspec 0.1.0+1 -> exit 1
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$ROOT"

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: scripts/check_version.sh <tag>" >&2
  exit 2
fi

tag="$1"
ver="${tag#v}"
if [[ "$ver" =~ ^(.+)-rc[0-9]+$ ]]; then
  ver="${BASH_REMATCH[1]}"
fi

if [[ ! -f pubspec.yaml ]]; then
  echo "error: pubspec.yaml not found in $ROOT" >&2
  exit 1
fi

# First "version:" line, e.g. "version: 0.1.0+1" -> "0.1.0"
raw="$(awk '/^version:/ { sub(/^version:[ \t]*/, ""); print; exit }' pubspec.yaml | tr -d '"\r[:space:]')"
pubver="${raw%%+*}"

if [[ -z "$pubver" ]]; then
  echo "error: no 'version:' line in pubspec.yaml" >&2
  exit 1
fi

if [[ "$ver" != "$pubver" ]]; then
  echo "error: tag '$tag' is version '$ver', but pubspec.yaml is version '$pubver'" >&2
  exit 1
fi

echo "ok: tag '$tag' matches pubspec.yaml version $pubver"
