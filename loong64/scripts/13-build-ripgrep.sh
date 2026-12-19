#!/bin/bash
# Build ripgrep 16.0.0 for loong64 and place it at $OPENCODE_RIPGREP_PATH.
# pcre2 is not a default feature and opencode does not use it, so the result
# only depends on libc/libgcc.
set -euo pipefail
source "$(dirname "$0")/config.sh"
cd "$SRC"
[ -d ripgrep-16.0.0 ] || git clone --depth 1 --branch 16.0.0 https://github.com/BurntSushi/ripgrep.git ripgrep-16.0.0
cd ripgrep-16.0.0
cargo build --release
strip -s target/release/rg
cp target/release/rg "$OPENCODE_RIPGREP_PATH"
"$OPENCODE_RIPGREP_PATH" --version
ldd "$OPENCODE_RIPGREP_PATH" | grep -E "pcre|not found" || true
