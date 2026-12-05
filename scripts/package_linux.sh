#!/usr/bin/env bash
# Usage: scripts/package_linux.sh <version>
#
# Run after `flutter build linux --release`. Creates
# dist/anime-watcher-<version>-linux-x64.tar.gz. Its single top folder is
# anime-watcher-<version>/ and holds: bundle/ (copied from
# build/linux/x64/release/bundle), install.sh, uninstall.sh, the desktop file
# io.github.ijaj.AnimeWatcher.desktop, LICENSE, NOTICE and README.md.
# A leading "v" in <version> is accepted and dropped. Exit 2 on bad usage,
# 1 if a required input is missing.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$ROOT"

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: scripts/package_linux.sh <version>" >&2
  exit 2
fi

ver="${1#v}"
if [[ ! "$ver" =~ ^[0-9A-Za-z._+-]+$ ]]; then
  echo "error: invalid version '$1'" >&2
  exit 2
fi

name="anime-watcher-$ver"
bundle_src="build/linux/x64/release/bundle"
desktop="io.github.ijaj.AnimeWatcher.desktop"
scripts=(packaging/linux/install.sh packaging/linux/uninstall.sh)
others=("packaging/linux/$desktop" LICENSE NOTICE README.md)

missing=()
[[ -d "$bundle_src" ]] || missing+=("$bundle_src/ (run: flutter build linux --release)")
[[ -f "$bundle_src/anime_watcher" ]] || missing+=("$bundle_src/anime_watcher")
for f in "${scripts[@]}" "${others[@]}"; do
  [[ -f "$f" ]] || missing+=("$f")
done
if (( ${#missing[@]} > 0 )); then
  printf 'error: missing input: %s\n' "${missing[@]}" >&2
  exit 1
fi

stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT

mkdir -- "$stage/$name"
cp -a -- "$bundle_src" "$stage/$name/bundle"
for f in "${scripts[@]}"; do
  cp -- "$f" "$stage/$name/"
  chmod 0755 -- "$stage/$name/$(basename -- "$f")"
done
for f in "${others[@]}"; do
  cp -- "$f" "$stage/$name/"
  chmod 0644 -- "$stage/$name/$(basename -- "$f")"
done

mkdir -p -- dist
out="dist/${name}-linux-x64.tar.gz"
tar --sort=name --owner=0 --group=0 --numeric-owner -C "$stage" -czf "$out" "$name"

echo "wrote $ROOT/$out"
