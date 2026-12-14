#!/bin/bash
# Install JS dependencies. On Debian loong64 this needs `node` and libnode-dev
# (node-gyp builds tree-sitter grammars). It can also be run on any loong64 host
# and the resulting node_modules copied over.
set -euo pipefail
source "$(dirname "$0")/config.sh"
export PATH="$(dirname "$BUN"):$PATH"
cd "$SRC/opencode"
bun install
