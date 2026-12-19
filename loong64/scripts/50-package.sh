#!/bin/bash
# Package the CLI as a .deb and as a standalone tar.gz.
set -euo pipefail
source "$(dirname "$0")/config.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"

BIN="$SRC/opencode/packages/cli/dist/cli-linux-loong64/bin"
OUTDIR="$OUT/$OPENCODE_VERSION"
mkdir -p "$OUTDIR"

bash "$HERE/pack-deb.sh" "$OPENCODE_VERSION" "$BIN" "$OUTDIR"
bash "$HERE/pack-standalone.sh" "$OPENCODE_VERSION" "$BIN" "$OUTDIR"
( cd "$OUTDIR" && sha256sum ./*.deb ./*.tar.gz ./*.tar.xz ./*.part-* > SHA256SUMS 2>/dev/null || true )
ls -lh "$OUTDIR"