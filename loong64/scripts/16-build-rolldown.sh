#!/bin/bash
# Vite 8 uses Rolldown, which has no linux-loong64 npm binding.
set -euo pipefail
source "$(dirname "$0")/config.sh"
export PATH="$TOOLCHAIN/cmake/bin:$PATH"
export CMAKE="$TOOLCHAIN/cmake/bin/cmake"
cd "$SRC"
[ -d rolldown-1.2.5 ] || git clone --depth 1 --branch v1.2.5 https://github.com/rolldown/rolldown.git rolldown-1.2.5
cd rolldown-1.2.5
cargo build --release -p rolldown_binding
R="$SRC/opencode/node_modules/.bun/rolldown@1.2.5/node_modules"
PKG="$R/@rolldown/binding-linux-loong64-gnu"
mkdir -p "$PKG" "$R/rolldown/dist/shared" "$R/rolldown/dist"
cp target/release/librolldown_binding.so "$PKG/rolldown-binding.linux-loong64-gnu.node"
cp "$PKG/rolldown-binding.linux-loong64-gnu.node" "$R/rolldown/dist/shared/rolldown-binding.linux-loong64-gnu.node"
cp "$PKG/rolldown-binding.linux-loong64-gnu.node" "$R/rolldown/dist/rolldown-binding.linux-loong64-gnu.node"
cat > "$PKG/package.json" <<'JSON'
{"name":"@rolldown/binding-linux-loong64-gnu","version":"1.2.5","main":"index.js"}
JSON
echo 'module.exports = require("./rolldown-binding.linux-loong64-gnu.node")' > "$PKG/index.js"
echo "installed $PKG"
