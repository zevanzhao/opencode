# Building opencode 2.5.1 for LoongArch64

Produced on a Loongson 3B6000, Debian forky/sid (la64v1.0, glibc), 24 CPUs.

## Component matrix

| Component | Version | Source | Why |
| --- | --- | --- | --- |
| bun | 1.4.0 (la64v1.0) | `phorcys/bun-loong64` release | no upstream loong64 build |
| Zig | 0.17.1 | ziglang.org `loongarch64-linux` | OpenTUI 0.9.13 |
| Zig | 0.16.0 | ziglang.org `loongarch64-linux` | Ghostty (PTY) |
| cmake | 4.4.5 | Debian loong64 packages | mimalloc (Rolldown) |
| opencode | 2.5.1 | `anomalyco/opencode` | target |
| OpenTUI | 0.9.13 | `anomalyco/opentui` | TUI native library |
| fff | 0.10.5 | `dmtrKovalenko/fff` | file search |
| Ghostty VT | `ab0b9da9…` | pinned by `process-daemon` | terminal emulation |
| lightningcss | 1.32.0 | `parcel-bundler/lightningcss` | Tailwind 4.3.3 |
| lightningcss | 1.33.0 | `parcel-bundler/lightningcss` | Vite 8 CSS minify |
| Rolldown | 1.2.5 | `rolldown/rolldown` | Vite 8 bundler |
| @parcel/watcher | 2.5.1 | built from `node_modules` | loong64 N-API binding |
| ripgrep | 16.0.0 | `BurntSushi/ripgrep` | embedded search binary |

## Patches

### `patches/opencode-2.5.1-loong64.patch`

- `packages/cli/script/build.ts` — loong64 target, sidecar loaders for OpenTUI,
  Parcel and FFF, iroh disabled, minify/splitting off for loong64.
- `packages/cli/script/opencode-pty.ts` — allow loong64 and embed
  `OPENCODE_PTY_BIN`; PTY is optional if the helper is absent.
- `packages/script/src/index.ts` — `OPENCODE_ALLOW_BUN_MISMATCH=1` skips the
  bun 1.4.4 check (we use 1.4.0).
- `script/native-arch.ts` — recognize LoongArch (ELF machine 258); only verify
  the main image for loong64.
- `packages/process-daemon/`
  - `src/ghostty/shim.c` + `build.rs` + `ffi.rs` + `mod.rs`: call
    `ghostty_formatter_terminal_new` through a Zig-compiled pointer-based shim.
    Rust and Zig disagree on the loong64 C ABI for the large formatter options
    struct; without the shim the formatter crashes or returns invalid values.
  - `src/ghostty/mod.rs`: guard zero-length `format_row`/`selection_text`.
  - `src/service.rs`: Ghostty scrollback capped at 10,000 lines; `format_rows`
    uses whole-screen `format(Plain)` instead of the crashing selection path;
    snapshots use plain text as the VT checkpoint.
- `packages/app/vite.pwa.ts` — disable the PWA/service worker when
  `OPENCODE_NO_PWA=1` (Workbox runs before Rolldown writes output).

### `patches/opentui-0.9.13-loong64.patch`

- adds `loongarch64-linux-gnu.2.36` to `SUPPORTED_TARGETS`;
- defines `__loongarch_grlen=64` for translate-c (otherwise Zig's glibc
  `bits/wordsize.h` fails with `#error unsupported ABI`).

## Build

```sh
export PREFIX=$HOME/loong64-build
./scripts/00-fetch.sh
./scripts/05-install-deps.sh
./scripts/12-build-parcel-watcher.sh
./scripts/13-build-ripgrep.sh
./scripts/10-build-opentui.sh
./scripts/20-build-fff.sh
./scripts/30-build-pty.sh
./scripts/18-setup-cmake.sh          # only needed for Rolldown/mimalloc
./scripts/15-build-lightningcss.sh 1.32.0
./scripts/15-build-lightningcss.sh 1.33.0
./scripts/16-build-rolldown.sh
./scripts/17-install-web-native.sh
./scripts/40-build-opencode.sh
./scripts/50-package.sh
```

`12-build-parcel-watcher.sh` rebuilds the `@parcel/watcher` N-API addon with
`node-gyp`. The phorcys 1.18.15 `watcher.node` was linked against
`libnode.so.127`, which a plain Debian loong64 system does not have; without
this step the service logs `watcher backend not supported` and file watching is
disabled. The rebuilt addon has no libnode dependency.

`13-build-ripgrep.sh` builds ripgrep 16.0.0 without pcre2 and installs it at
`$OPENCODE_RIPGREP_PATH`; `40-build-opencode.sh` embeds it. The deb's ripgrep
dependency is removed (it depends on libc6, ca-certificates and libgcc-s1).

`40-build-opencode.sh` sets `OPENCODE_NO_PWA=1`, runs
`bun .../script/build.ts --single --skip-install`, embeds the PTY helper and the
local ripgrep binary. The app build (`vite build`) spawns `node`, so `node` must work
before this step.

## Native Web UI modules

Vite 8 no longer uses Rollup for bundling: it uses **Rolldown**, and CSS
minification uses **lightningcss**. Neither ships a linux-loong64 npm package.
Tailwind 4 also needs `@tailwindcss/oxide`, which falls back to WASI on loong64.

Build the two lightningcss versions (they are ordinary napi-rs Rust crates):

```sh
git clone --depth 1 --branch v1.32.0 https://github.com/parcel-bundler/lightningcss
cargo build --release -p lightningcss_node
cp target/release/liblightningcss_node.so \
  opencode/node_modules/.bun/lightningcss@1.32.0/node_modules/lightningcss/lightningcss.linux-loong64-gnu.node
# repeat with v1.33.0 for lightningcss@1.33.0
```

Build Rolldown 1.2.5 (needs cmake because mimalloc uses it):

```sh
git clone --depth 1 --branch v1.2.5 https://github.com/rolldown/rolldown
PATH="$PREFIX/toolchain/cmake/bin:$PATH" cargo build --release -p rolldown_binding
# place target/release/librolldown_binding.so as:
#   node_modules/.bun/rolldown@1.2.5/node_modules/@rolldown/binding-linux-loong64-gnu/rolldown-binding.linux-loong64-gnu.node
#   .../rolldown/dist/shared/rolldown-binding.linux-loong64-gnu.node
#   .../rolldown/dist/rolldown-binding.linux-loong64-gnu.node
```

`@rolldown/binding-wasm32-wasi` is not usable: the loong64 Node build has no
WebAssembly SIMD.

Install the remaining native packages with `scripts/17-install-web-native.sh`:
`@rollup/rollup-linux-loong64-gnu@4.62.4`, `@esbuild/linux-loong64` for the
esbuild versions in the tree, and `@tailwindcss/oxide-wasm32-wasi@4.3.3`.

## Why the sidecars?

`bun build --compile` produces one executable, but loong64 native libraries
cannot be loaded from bun's virtual `$bunfs`. The build writes `libopentui.so`,
`parcel-watcher.node` and `libfff_c.so` next to the executable and patches each
loader to resolve `path.dirname(process.execPath)`.

## Debian node quirk

Debian's `node` externalizes built-ins to `/usr/share/nodejs` and compiles the
path in. If you copy `node` + `libnode.so.*` to a machine without that
directory, node aborts with `Cannot load externalized builtin`. Workaround:
bind-mount a minimal `/usr/share/nodejs` tree (`undici/undici-fetch.js`,
`acorn/dist/acorn.js`, `acorn-walk/dist/walk.js`) inside `unshare -rm`.

## Troubleshooting

- **OpenTUI: `unsupported ABI` in `bits/wordsize.h`** — apply the
  `__loongarch_grlen=64` macro from the OpenTUI patch.
- **Ghostty: `no field named 'build_root'` / requires v0.16.0** — use Zig 0.16.0
  for `30-build-pty.sh`.
- **Ghostty: `Ghostty rejected an invalid value` / crashes in the formatter** —
  the Rust/Zig struct-by-value ABI mismatch; keep the `shim.c` and build it with
  the same Zig as libghostty-vt.
- **Ghostty: `HttpConnectionClosing` while fetching deps** — pre-populate the
  Zig package cache; the dependency names/hashes are in Ghostty's
  `build.zig.zon`. `zig fetch <url>` needs a package as cwd; serve tarballs over
  local HTTP or run `zig fetch .` inside an extracted package.
- **`cmake` not installed** — `scripts/18-setup-cmake.sh` downloads Debian's
  cmake + `librhash1` + `libjsoncpp26` into `$PREFIX/toolchain/cmake`.
- **Rolldown wasm: `Wasm SIMD unsupported`** — use the native binding.
- **PWA: "Couldn't find configuration for either precaching or runtime
  caching"** — build with `OPENCODE_NO_PWA=1`.
- **`watcher backend not supported` / `libnode.so.127` missing** — rebuild
  `@parcel/watcher` with `scripts/12-build-parcel-watcher.sh`; the phorcys
  sidecar is a Node addon linked against Node 22's libnode.
- **bun 1.4.4/1.4.5**: they pin WebKit `d6375c72`, while loong64 only has
  `c9ad5813` prebuilts; keep bun 1.4.0 or build WebKit first.
- **`@ff-labs/fff-bun` missing after `bun install`** — its `cpu` field is
  `["x64","arm64"]`; `40-build-opencode.sh` installs it manually.
- **Native arch verification fails on embedded x64 libraries** — the loong64
  patch only verifies the main executable image.

## Verification

```sh
opencode --version
opencode models | head
timeout 5 script -qec './opencode --standalone' /dev/null   # TUI
timeout 5 ./opencode serve --port 5999                      # server
curl -s http://127.0.0.1:5999/ | head                        # embedded Web UI
# persistent PTY: POST /api/experimental/session/:id/terminal, then snapshot
```