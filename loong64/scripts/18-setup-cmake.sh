#!/bin/bash
# Rolldown's mimalloc dependency needs cmake. Debian's cmake package can be
# unpacked into the prefix without root, together with its two missing libs.
set -euo pipefail
source "$(dirname "$0")/config.sh"
M=https://mirrors.tuna.tsinghua.edu.cn/debian/pool/main
D="$TOOLCHAIN/cmake-root"
mkdir -p "$D" "$TOOLCHAIN/cmake/bin" "$TOOLCHAIN/dl"
cd "$TOOLCHAIN/dl"
get() { [ -f "$2" ] || curl -fL -o "$2" "$1"; dpkg-deb -x "$2" "$D"; }
get "$M/c/cmake/cmake_4.4.5-1_loong64.deb" cmake.deb
get "$M/c/cmake/cmake-data_4.4.5-1_all.deb" cmake-data.deb
get "$M/r/rhash/librhash1_1.4.6-1.1+b1_loong64.deb" librhash.deb
get "$M/libj/libjsoncpp/libjsoncpp26_1.9.8-2_loong64.deb" libjsoncpp.deb
cat > "$TOOLCHAIN/cmake/bin/cmake" <<WRAP
#!/bin/sh
export CMAKE_ROOT="$D/usr/share/cmake-4.4"
export LD_LIBRARY_PATH="$D/usr/lib/loongarch64-linux-gnu:\$LD_LIBRARY_PATH"
exec "$D/usr/bin/cmake" "\$@"
WRAP
chmod +x "$TOOLCHAIN/cmake/bin/cmake"
"$TOOLCHAIN/cmake/bin/cmake" --version
