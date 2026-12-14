#!/bin/bash
# Build libopentui.so for linux-loong64 from OpenTUI 0.9.13.
# Video (FFmpeg) is disabled: opencode's TUI does not need it.
set -euo pipefail
source "$(dirname "$0")/config.sh"

export PATH="$(dirname "$ZIG17"):$PATH"
cd "$SRC/opentui/packages/native"
sh scripts/prepare-zig-deps.sh
zig build -Doptimize=ReleaseFast -Dvideo=false

cp lib/loongarch64-linux/libopentui.so "$OPENTUI_LOONG64_LIB"
file "$OPENTUI_LOONG64_LIB"
ls -lh "$OPENTUI_LOONG64_LIB"