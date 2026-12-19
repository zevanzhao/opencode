#!/bin/bash
# Build libfff_c.so for linux-loong64 from fff v0.10.5.
set -euo pipefail
source "$(dirname "$0")/config.sh"

cd "$SRC/fff"
cargo build -p fff-c --release
cp target/release/libfff_c.so "$FFF_LOONG64_LIB"
file "$FFF_LOONG64_LIB"
ls -lh "$FFF_LOONG64_LIB"