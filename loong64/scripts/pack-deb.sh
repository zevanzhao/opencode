#!/bin/bash
# Usage: pack-deb.sh <version> <dist-bin-dir> <out-dir> [arch]
set -euo pipefail
VER="${1:?version}"; BIN="${2:?dist bin dir}"; OUT="${3:?out dir}"; ARCH="${4:-loong64}"
NAME=opencode
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/DEBIAN" "$WORK/usr/lib/opencode" "$WORK/usr/bin" "$WORK/usr/share/doc/$NAME"
for f in opencode libopentui.so parcel-watcher.node libfff_c.so; do
  [ -f "$BIN/$f" ] || { echo "missing $BIN/$f" >&2; exit 1; }
done
install -m755 "$BIN/opencode" "$WORK/usr/lib/opencode/opencode"
install -m755 "$BIN/libopentui.so" "$WORK/usr/lib/opencode/libopentui.so"
install -m755 "$BIN/parcel-watcher.node" "$WORK/usr/lib/opencode/parcel-watcher.node"
install -m755 "$BIN/libfff_c.so" "$WORK/usr/lib/opencode/libfff_c.so"
cat > "$WORK/usr/bin/opencode" <<'WRAP'
#!/bin/sh
exec /usr/lib/opencode/opencode "$@"
WRAP
chmod 755 "$WORK/usr/bin/opencode"
cat > "$WORK/usr/share/doc/$NAME/copyright" <<'CPR'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: opencode
Source: https://github.com/anomalyco/opencode (fork: https://github.com/phorcys/opencode-loong64)

Files: *
Copyright: opencode contributors
License: MIT
 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:
 .
 The above copyright notice and this permission notice shall be included in all
 copies or substantial portions of the Software.
 .
 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 SOFTWARE.
CPR
SIZE="$(du -sk "$WORK/usr" | awk '{print $1}')"
cat > "$WORK/DEBIAN/control" <<CTRL
Package: $NAME
Version: $VER
Section: devel
Priority: optional
Architecture: $ARCH
Maintainer: zevanzhao <yafanzhao@163.com>
Installed-Size: $SIZE
Depends: libc6 (>= 2.38), ca-certificates, libgcc-s1
Homepage: https://github.com/anomalyco/opencode
Description: The open source AI coding agent (LoongArch64 build)
 OpenCode is an AI coding agent. This package contains a native
 LoongArch64 (loong64) build produced from the v$VER source tree
 with LoongArch64 platform patches.
CTRL
mkdir -p "$OUT"
dpkg-deb --build --root-owner-group "$WORK" "$OUT/${NAME}_${VER}_${ARCH}.deb" >/dev/null
echo "built $OUT/${NAME}_${VER}_${ARCH}.deb"
