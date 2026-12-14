#!/bin/bash
# Fetch toolchain and sources for the loong64 build.
set -euo pipefail
source "$(dirname "$0")/config.sh"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$TOOLCHAIN"

fetch() {
  local url="$1" file="$2" sha="$3"
  if [ ! -f "$file" ]; then
    echo "downloading $file"
    curl -fL --retry 3 -o "$file" "$url"
  fi
  echo "$sha  $file" | sha256sum -c -
}

# 1. Bun built for LoongArch64 (la64v1.0) by phorcys/bun-loong64.
BUN_URL="https://github.com/phorcys/bun-loong64/releases/download/bun-loong64-1.4.0-la64v1.0/bun-linux-loong64-1.4.0-la64v1.0.tar.gz"
fetch "$BUN_URL" bun.tar.gz 017e57b8af6a7bcd199595394cea36e6a987e7e765113a4e39084df8dacaed87
[ -d bun-linux-loong64 ] || tar -xzf bun.tar.gz

# 2. Zig: 0.17.1 for OpenTUI 0.9.13, 0.16.0 for Ghostty (PTY service).
fetch "https://ziglang.org/download/0.17.1/zig-loongarch64-linux-0.17.1.tar.xz" zig-0.17.1.tar.xz \
  cc698ceda768c2bd94eb15dfa53496da94bc432f20ac713b60798b9f319cc228
[ -d zig-loongarch64-linux-0.17.1 ] || tar -xf zig-0.17.1.tar.xz
fetch "https://ziglang.org/download/0.16.0/zig-loongarch64-linux-0.16.0.tar.xz" zig-0.16.0.tar.xz \
  2503be8ecc5965f1f7962471d267d9f83fcb3cc2f7ff78ac34093b9722bbea93
[ -d zig-loongarch64-linux-0.16.0 ] || tar -xf zig-0.16.0.tar.xz

# 3. Sources.
cd "$SRC"
[ -d opencode ] || git clone --depth 1 --branch "v$OPENCODE_VERSION" https://github.com/anomalyco/opencode.git opencode
[ -d opentui ]  || git clone --depth 1 --branch v0.9.13 https://github.com/anomalyco/opentui.git opentui
[ -d fff ]      || (git clone --depth 1 https://github.com/dmtrKovalenko/fff.git fff && git -C fff fetch --depth 1 origin tag v0.10.5 && git -C fff checkout -f v0.10.5)

# 4. Apply the loong64 patches.
if ! git -C opencode apply --check "$REPO_ROOT/patches/opencode-2.5.1-loong64.patch" 2>/dev/null; then
  echo "opencode patch already applied or does not apply cleanly"
else
  git -C opencode apply "$REPO_ROOT/patches/opencode-2.5.1-loong64.patch"
fi
if ! git -C opentui apply --check "$REPO_ROOT/patches/opentui-0.9.13-loong64.patch" 2>/dev/null; then
  echo "opentui patch already applied or does not apply cleanly"
else
  git -C opentui apply "$REPO_ROOT/patches/opentui-0.9.13-loong64.patch"
fi

# 5. Parcel watcher binding for linux-loong64 (same @parcel/watcher 2.5.1 that
#    opencode 1.18.15 and 2.5.1 use). Taken from the phorcys 1.18.15 release.
if [ ! -f "$PARCEL_WATCHER_LOONG64_NODE" ]; then
  tmp="$(mktemp -d)"
  curl -fL --retry 3 -o "$tmp/w.tgz" \
    https://github.com/phorcys/opencode-loong64/releases/download/v1.18.15/opencode-linux-loong64-1.18.15.tgz
  tar -xzf "$tmp/w.tgz" -C "$tmp" package/bin/parcel-watcher.node
  cp "$tmp/package/bin/parcel-watcher.node" "$PARCEL_WATCHER_LOONG64_NODE"
  rm -rf "$tmp"
fi

echo "sources and toolchain ready under $PREFIX"