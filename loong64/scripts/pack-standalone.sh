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
cp -f "$OUT/opencode-linux-loong64-${VER}.tar.gz" "$OUT/opencode-linux-loong64.tar.gz"
echo "built $OUT/opencode-linux-loong64-${VER}.tar.gz"
