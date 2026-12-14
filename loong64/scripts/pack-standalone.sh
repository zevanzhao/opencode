#!/bin/bash
# Usage: pack-standalone.sh <version> <dist-bin-dir> <out-dir>
set -euo pipefail
VER="${1:?version}"; BIN="${2:?dist bin dir}"; OUT="${3:?out dir}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp -a "$BIN/opencode" "$BIN/libopentui.so" "$BIN/parcel-watcher.node" "$BIN/libfff_c.so" "$WORK/"
chmod 755 "$WORK"/*
mkdir -p "$OUT"
tar -czf "$OUT/opencode-linux-loong64-${VER}.tar.gz" -C "$WORK" .
tar -cJf "$OUT/opencode-linux-loong64-${VER}.tar.xz" -C "$WORK" .
cp -f "$OUT/opencode-linux-loong64-${VER}.tar.gz" "$OUT/opencode-linux-loong64.tar.gz"
# GitHub's per-file limit is 100 MiB; split the larger gzip for branch uploads.
if [ "$(stat -c%s "$OUT/opencode-linux-loong64-${VER}.tar.gz")" -gt 104857600 ]; then
  rm -f "$OUT"/opencode-linux-loong64-${VER}.tar.gz.part-*
  split -b 90M "$OUT/opencode-linux-loong64-${VER}.tar.gz" "$OUT/opencode-linux-loong64-${VER}.tar.gz.part-"
fi
echo "built $OUT/opencode-linux-loong64-${VER}.tar.gz and .tar.xz"
