#!/bin/bash
# Common paths for the LoongArch64 (loong64) build.
# Override PREFIX to build somewhere else.
set -euo pipefail

export PREFIX="${PREFIX:-$HOME/loong64-build}"
export SRC="$PREFIX/src"
export DEPS="$PREFIX/deps"
export TOOLCHAIN="$PREFIX/toolchain"
export OUT="$PREFIX/out"

export BUN="$TOOLCHAIN/bun-linux-loong64/bin/bun"
export ZIG17="$TOOLCHAIN/zig-loongarch64-linux-0.17.1/zig"
export ZIG16="$TOOLCHAIN/zig-loongarch64-linux-0.16.0/zig"

export OPENCODE_VERSION="${OPENCODE_VERSION:-2.6.1}"

mkdir -p "$SRC" "$DEPS/$OPENCODE_VERSION" "$TOOLCHAIN" "$OUT"

# Native libraries consumed by the opencode build.
export OPENTUI_LOONG64_LIB="$DEPS/$OPENCODE_VERSION/libopentui.so"
export PARCEL_WATCHER_LOONG64_NODE="$DEPS/$OPENCODE_VERSION/parcel-watcher.node"
export FFF_LOONG64_LIB="$DEPS/$OPENCODE_VERSION/libfff_c.so"
export OPENCODE_PTY_BIN="$DEPS/$OPENCODE_VERSION/opencode-pty"
export OPENCODE_RIPGREP_PATH="$DEPS/$OPENCODE_VERSION/rg"
export OPENCODE_WEB_DIR="$DEPS/$OPENCODE_VERSION/web"