#!/bin/bash
# Extract the architecture-independent Rune Web UI bundle from the official
# opencode <version> linux-x64 npm package.
#
# opencode 2.6 no longer builds a Vite app for the Web UI: the browser UI is a
# Rust/wasm32 "Rune" bundle that the CLI embeds as a brotli-compressed archive
# (index.html, boot.js, app.js, app_bg.wasm, fonts, ...). The bundle does not
# contain native code, so the x64 build is byte-identical to what a loong64
# source build would produce. Reusing it avoids a wasm32 + wasm-bindgen +
# binaryen + pwsh toolchain on LoongArch.
#
# Output: $OPENCODE_WEB_DIR (default $DEPS/$OPENCODE_VERSION/web)
set -euo pipefail
source "$(dirname "$0")/config.sh"

VERSION="${OPENCODE_VERSION}"
OUT="${OPENCODE_WEB_DIR:-$DEPS/$VERSION/web}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PKG="@opencode/cli-linux-x64"
URL="https://registry.npmjs.org/${PKG}/-/cli-linux-x64-${VERSION}.tgz"
# sha512 from the npm registry metadata for 2.6.7; override for other versions.
INTEGRITY="${OPENCODE_X64_INTEGRITY:-sha512-4pfpm0qmYurFPWJe30ev/hw6BTub0mgdLkBgqukTsQxwOh/DIF0erJsB0mSbT6VSMJS8i/ZyHlMOQVAvSfbvRA==}"

echo "downloading $URL"
SIZE="$(curl -sS -r 0-0 -D - -o /dev/null "$URL" | awk 'tolower($1)=="content-range:"{split($0,a,"/"); print a[2]}' | tr -d '\r' | tail -1)"
if [ -z "$SIZE" ]; then
  echo "could not determine tarball size" >&2
  exit 1
fi

# npm/Cloudflare supports byte ranges; a single connection to the registry is
# slow and may stall, so fetch fixed-size chunks in parallel.
N=24
CHUNK=$(( (SIZE + N - 1) / N ))
for i in $(seq 0 $((N - 1))); do
  start=$((i * CHUNK))
  end=$((start + CHUNK - 1))
  [ "$end" -ge "$SIZE" ] && end=$((SIZE - 1))
  curl -sS --retry 6 --retry-all-errors -r "${start}-${end}" -o "$TMP/part-$(printf %02d "$i")" "$URL" &
done
wait
cat "$TMP"/part-* > "$TMP/pkg.tgz"

ACTUAL="sha512-$(openssl dgst -sha512 -binary "$TMP/pkg.tgz" | base64 -w0)"
if [ -n "$INTEGRITY" ] && [ "$ACTUAL" != "$INTEGRITY" ]; then
  echo "integrity mismatch: expected $INTEGRITY, got $ACTUAL" >&2
  exit 1
fi

tar -xzf "$TMP/pkg.tgz" -C "$TMP" package/bin/opencode
python3 - "$TMP/package/bin/opencode" "$OUT" <<'PY'
import brotli, json, os, shutil, sys

binary, out = sys.argv[1], sys.argv[2]
data = open(binary, "rb").read()

# The archive is a little-endian u32 JSON-index length, the JSON index of each
# asset's [offset, length], then the brotli-compressed bodies. Locate the index
# by its last key and walk back to the object start.
needle = b'"app_bg.wasm"'
candidates = []
start = 0
while True:
    i = data.find(needle, start)
    if i < 0:
        break
    start = i + 1
    j = data.rfind(b"{", max(0, i - 300000), i)
    if j < 4:
        continue
    length = int.from_bytes(data[j - 4:j], "little")
    if length <= 0 or j + length > len(data):
        continue
    try:
        doc = json.loads(data[j:j + length].decode())
    except Exception:
        continue
    if all(k in doc for k in ("index.html", "app.js", "app_bg.wasm")):
        candidates.append((j, length, doc))
if not candidates:
    raise SystemExit("web asset archive not found in the official binary")

j, length, doc = candidates[0]
body = j + length
shutil.rmtree(out, ignore_errors=True)
os.makedirs(out, exist_ok=True)
total = 0
for key, (offset, size) in doc.items():
    raw = data[body + offset:body + offset + size]
    decoded = brotli.decompress(raw)
    dest = os.path.join(out, key)
    parent = os.path.dirname(dest)
    if parent:
        os.makedirs(parent, exist_ok=True)
    with open(dest, "wb") as fh:
        fh.write(decoded)
    total += len(decoded)
required = ["index.html", "boot.js", "app.js", "app_bg.wasm"]
missing = [r for r in required if not os.path.exists(os.path.join(out, r))]
if missing:
    raise SystemExit(f"extracted bundle is missing: {missing}")
print(f"extracted {len(doc)} files ({total / 1048576:.1f} MiB) to {out}")
PY

echo "web bundle: $OUT"
