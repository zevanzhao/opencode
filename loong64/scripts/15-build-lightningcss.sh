#!/bin/bash
# Build lightningcss_node for loong64 and install it into opencode's tree.
# Usage: 15-build-lightningcss.sh 1.32.0|1.33.0
set -euo pipefail
source "$(dirname "$0")/config.sh"
V="${1:?lightningcss version}"
cd "$SRC"
[ -d "lightningcss-$V" ] || git clone --depth 1 --branch "v$V" https://github.com/parcel-bundler/lightningcss.git "lightningcss-$V"
cd "lightningcss-$V"
cargo build --release -p lightningcss_node
DEST="$SRC/opencode/node_modules/.bun/lightningcss@$V/node_modules/lightningcss"
mkdir -p "$DEST"
cp target/release/liblightningcss_node.so "$DEST/lightningcss.linux-loong64-gnu.node"
echo "installed $DEST/lightningcss.linux-loong64-gnu.node"
