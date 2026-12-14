#!/bin/bash
# Install the remaining native/optional packages used by the Web UI build.
set -euo pipefail
source "$(dirname "$0")/config.sh"
cd "$SRC/opencode"

fetch() {
  local name="$1" ver="$2" dest="$3" base enc tmp
  base="${name##*/}"
  enc="$(python3 -c 'import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe="@"))' "$name")"
  tmp="$(mktemp)"
  curl -fsSL -o "$tmp" "https://registry.npmjs.org/$enc/-/$base-$ver.tgz"
  rm -rf "$dest"; mkdir -p "$dest"
  tar -xzf "$tmp" -C "$dest" --strip-components=1
  rm -f "$tmp"
}

# Rollup 4.62.4 (Vite 8's CSS/JS pipeline)
fetch @rollup/rollup-linux-loong64-gnu 4.62.4 \
  node_modules/.bun/rollup@4.62.4/node_modules/@rollup/rollup-linux-loong64-gnu
mkdir -p node_modules/@rollup packages/app/node_modules/@rollup
cp -a node_modules/.bun/rollup@4.62.4/node_modules/@rollup/rollup-linux-loong64-gnu node_modules/@rollup/
cp -a node_modules/.bun/rollup@4.62.4/node_modules/@rollup/rollup-linux-loong64-gnu packages/app/node_modules/@rollup/

# esbuild binaries for every version in the tree
for v in 0.28.1 0.28.2 0.25.12 0.25.4 0.19.12 0.18.20; do
  [ -d "node_modules/.bun/esbuild@$v" ] || continue
  fetch @esbuild/linux-loong64 "$v" "node_modules/.bun/esbuild@$v/node_modules/@esbuild/linux-loong64"
done
mkdir -p node_modules/@esbuild
cp -a node_modules/.bun/esbuild@0.28.2/node_modules/@esbuild/linux-loong64 node_modules/@esbuild/ 2>/dev/null || true

# Tailwind 4.3.3 oxide fallback (WASI)
fetch @tailwindcss/oxide-wasm32-wasi 4.3.3 \
  node_modules/.bun/@tailwindcss+oxide@4.3.3/node_modules/@tailwindcss/oxide-wasm32-wasi
mkdir -p node_modules/@tailwindcss
cp -a node_modules/.bun/@tailwindcss+oxide@4.3.3/node_modules/@tailwindcss/oxide-wasm32-wasi node_modules/@tailwindcss/
echo "web native packages installed"
