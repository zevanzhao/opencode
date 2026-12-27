# Baseline: opencode 1.18.15 for LoongArch64

The 1.18.15 build is a known-good baseline produced with the existing
[phorcys/opencode-loong64](https://github.com/phorcys/opencode-loong64) branch.
It validates the toolchain and packaging flow before porting 2.5.1.

## Source

```sh
git clone --depth 1 --branch loong64-v1.18.15 \
  https://github.com/phorcys/opencode-loong64.git opencode-1.18.15
```

## Native pieces

Either reuse the native libraries from the phorcys 1.18.15 release:

```sh
curl -LO https://github.com/phorcys/opencode-loong64/releases/download/v1.18.15/opencode-linux-loong64-1.18.15.tgz
tar -xzf opencode-linux-loong64-1.18.15.tgz
# package/bin/{libopentui.so,parcel-watcher.node,libfff_c.so}
```

or build them from source (OpenTUI `loong64-v0.4.5`, fff, parcel watcher) as
described in the 2.5.1 guide.

## Build

```sh
cd opencode-1.18.15
export PATH="$HOME/.bun/bin:$PATH"
export OPENCODE_VERSION=1.18.15 OPENCODE_CHANNEL=latest
export OPENTUI_LOONG64_LIB=/path/to/libopentui.so
export PARCEL_WATCHER_LOONG64_NODE=/path/to/parcel-watcher.node
export FFF_LOONG64_LIB=/path/to/libfff_c.so

# node_modules can be installed on any loong64 Debian host and copied over.
bun install
bash script/loong64-setup.sh

bun run ./packages/opencode/script/build.ts \
  --single --skip-install --skip-embed-web-ui
```

`--skip-embed-web-ui` is used because the embedded browser UI needs
`lightningcss`, which has no linux-loong64 build.

## Package

```sh
BIN=packages/opencode/dist/opencode-linux-loong64/bin
bash pack-deb.sh 1.18.15 "$BIN" out/1.18.15
bash pack-standalone.sh 1.18.15 "$BIN" out/1.18.15
```

Result: `opencode_1.18.15_loong64.deb` and
`opencode-linux-loong64-1.18.15.tar.gz`, both verified with
`opencode --version` on the 3B6000.