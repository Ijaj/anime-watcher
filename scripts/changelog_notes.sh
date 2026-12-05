#!/usr/bin/env bash
# Usage: scripts/changelog_notes.sh <version>
#
# Print the body of the "## [<version>]" section of CHANGELOG.md: the lines
# after the heading, up to the next "## " heading or link-reference line,
# with leading and trailing blank lines removed. Matches headings such as
# "## [0.1.0] - Unreleased" and "## [0.1.0] - 2026-12-20". A leading "v" is
# accepted. Pass the bare version: a "-rcN" suffix must be stripped by the
# caller (it is not part of the heading and will not match).
#
# Exit 1 if the section is missing or empty; exit 2 on bad usage.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$ROOT"

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: scripts/changelog_notes.sh <version>" >&2
  exit 2
fi

ver="${1#v}"
if [[ ! "$ver" =~ ^[0-9A-Za-z._+-]+$ ]]; then
  echo "error: invalid version '$1'" >&2
  exit 2
fi

if [[ ! -f CHANGELOG.md ]]; then
  echo "error: CHANGELOG.md not found in $ROOT" >&2
  exit 1
fi

# awk exits 3 when the heading is not found, so the shell can tell
# "missing" apart from other failures.
status=0
body="$(awk -v prefix="## [$ver]" '
  BEGIN { found = 0; started = 0; blanks = 0 }
  { sub(/\r$/, "") }
  !found {
    if (index($0, prefix) == 1) {
      rest = substr($0, length(prefix) + 1)
      if (rest == "" || rest ~ /^[ \t]/) found = 1
    }
    next
  }
  /^## / || /^\[[^]]+\]:[ \t]/ { exit }
  /^[ \t]*$/ { blanks++; next }
  {
    for (i = 0; started && i < blanks; i++) print ""
    blanks = 0
    started = 1
    print
  }
  END { if (!found) exit 3 }
' CHANGELOG.md)" || status=$?

if [[ $status -eq 3 ]]; then
  echo "error: no '## [$ver]' section in CHANGELOG.md" >&2
  exit 1
fi
if [[ $status -ne 0 ]]; then
  echo "error: could not read CHANGELOG.md" >&2
  exit 1
fi
if [[ -z "$body" ]]; then
  echo "error: the '## [$ver]' section in CHANGELOG.md is empty" >&2
  exit 1
fi

printf '%s\n' "$body"
