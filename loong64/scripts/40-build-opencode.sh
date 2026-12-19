#!/bin/bash
# Build the opencode 2.6.1 CLI for linux-loong64.
set -euo pipefail
source "$(dirname "$0")/config.sh"

export PATH="$(dirname "$BUN"):$PATH"
export OPENCODE_ALLOW_BUN_MISMATCH=1
export OPENCODE_CHANNEL=latest
# 2.6 embeds the Rune Web UI bundle (architecture-independent wasm/js/html).
# scripts/14-extract-web-bundle.sh takes it from the official 2.6.1 x64 npm
# package, so no wasm toolchain is needed on loong64.
export OPENCODE_WEB_DIR="${OPENCODE_WEB_DIR:-$DEPS/$OPENCODE_VERSION/web}"
if [ ! -f "$OPENCODE_WEB_DIR/index.html" ]; then
  echo "warning: $OPENCODE_WEB_DIR/index.html is missing; building headless (no Web UI)"
  unset OPENCODE_WEB_DIR
fi

cd "$SRC/opencode"

if [ ! -d node_modules ]; then
  echo "node_modules is missing; running bun install (needs node + libnode headers on Debian)"
  bun install
fi

# Bun skips @ff-labs/fff-bun on loong64 because its package.json advertises
# cpu: ["x64", "arm64"]. Install it manually; the build replaces its native
# loader with the loong64 sidecar built by scripts/20-build-fff.sh.
if [ ! -d packages/core/node_modules/@ff-labs/fff-bun ]; then
  tmp="$(mktemp -d)"
  curl -fL --retry 3 -o "$tmp/fff.tgz" https://registry.npmjs.org/@ff-labs/fff-bun/-/fff-bun-0.10.5.tgz
  for dest in node_modules/@ff-labs/fff-bun packages/core/node_modules/@ff-labs/fff-bun; do
    mkdir -p "$(dirname "$dest")"; rm -rf "$dest"; mkdir -p "$dest"
    tar -xzf "$tmp/fff.tgz" -C "$dest" --strip-components=1
  done
  rm -rf "$tmp"
fi

if [ ! -x "$OPENCODE_RIPGREP_PATH" ]; then
  echo "missing $OPENCODE_RIPGREP_PATH; run scripts/13-build-ripgrep.sh" >&2
  exit 1
fi
export OPENCODE_RIPGREP_PATH

if [ -x "$OPENCODE_PTY_BIN" ]; then
  export OPENCODE_PTY_BIN
else
  unset OPENCODE_PTY_BIN
  echo "warning: opencode-pty is not built; the embedded terminal will be disabled"
fi

# OPENCODE_RIPGREP_PATH embeds the locally built ripgrep 16.0.0.
# `--skip-web-ui` is only needed when OPENCODE_WEB_DIR is unavailable.
bun run ./packages/cli/script/build.ts --single --skip-install

echo "binary: $SRC/opencode/packages/cli/dist/cli-linux-loong64/bin/opencode"