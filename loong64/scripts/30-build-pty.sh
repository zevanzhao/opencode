#!/bin/bash
# Build the opencode-pty helper for linux-loong64 (optional: integrated terminal).
# Ghostty's build requires Zig 0.16.0 (not the 0.17.1 used by OpenTUI).
set -euo pipefail
source "$(dirname "$0")/config.sh"

export PATH="$(dirname "$ZIG16"):$PATH"
# The opencode build pins a portable CPU for release Ghostty builds.
export OPENCODE_ZIG_CPU=baseline
cd "$SRC/opencode/packages/process-daemon"
cargo build --release

cp target/release/opencode-pty "$OPENCODE_PTY_BIN"
file "$OPENCODE_PTY_BIN"
"$OPENCODE_PTY_BIN" --help >/dev/null 2>&1 || true
ls -lh "$OPENCODE_PTY_BIN"