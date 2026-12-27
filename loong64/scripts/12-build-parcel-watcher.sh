#!/bin/bash
# Build @parcel/watcher 2.5.1 for loong64. The sidecar from the phorcys 1.18.15
# release links libnode.so.127, which is absent on a plain Debian loong64 system.
# Building it here produces a N-API addon with no libnode dependency.
set -euo pipefail
source "$(dirname "$0")/config.sh"

export PATH="$(dirname "$BUN"):$PATH"
command -v node-gyp >/dev/null || bun add -g node-gyp

cd "$SRC/opencode"
PKG="$(find node_modules/.bun -maxdepth 1 -type d -name '@parcel+watcher@2.5.1*' | head -1)"
[ -n "$PKG" ] || { echo "run scripts/05-install-deps.sh first" >&2; exit 1; }
cd "$PKG/node_modules/@parcel/watcher"
export npm_config_nodedir="${NODE_NODEDIR:-$HOME/node-dev}"
export npm_config_python="$(command -v python3)"
node-gyp rebuild
cp build/Release/watcher.node "$PARCEL_WATCHER_LOONG64_NODE"
if ldd "$PARCEL_WATCHER_LOONG64_NODE" | grep -q libnode; then
  echo "warning: watcher.node still links libnode; set NODE_NODEDIR to a matching node dev tree" >&2
fi
echo "installed $PARCEL_WATCHER_LOONG64_NODE"
