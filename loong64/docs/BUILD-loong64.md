# Building opencode 2.6.7 for LoongArch64

Produced on a Loongson 3B6000, Debian forky/sid (la64v1.0, glibc), 24 CPUs.

## Component matrix

| Component | Version | Source | Why |
| --- | --- | --- | --- |
| bun | 1.4.0 (la64v1.0) | `phorcys/bun-loong64` release | no upstream loong64 build |
| Zig | 0.17.1 | ziglang.org `loongarch64-linux` | OpenTUI 0.9.18 |
| Zig | 0.16.0 | ziglang.org `loongarch64-linux` | Ghostty (PTY) |
| opencode | 2.6.7 | `anomalyco/opencode` | target |
| OpenTUI | 0.9.18 | `anomalyco/opentui` | TUI native library |
| fff | 0.10.5 | `dmtrKovalenko/fff` | file search |
| Ghostty VT | `ab0b9da9…` | pinned by `process-daemon` | terminal emulation |
| @parcel/watcher | 2.5.1 | built from `node_modules` | loong64 N-API binding |
| ripgrep | 16.0.0 | `BurntSushi/ripgrep` | embedded search binary |
| Web UI | 2.6.7 Rune bundle | official `@opencode/cli-linux-x64@2.6.7` | wasm is architecture-independent |

opencode 2.6 removed the Vite/Solid `packages/app` Web UI. The browser UI is now
a Rust/wasm32 "Rune" bundle built in `packages/desktop/apps/web`; the CLI embeds
a brotli-compressed archive of `index.html`, `boot.js`, `app.js`,
`app_bg.wasm`, fonts and PWA assets. Building that bundle from source would
need a wasm32 toolchain, wasm-bindgen, Binaryen and pwsh. Since it contains no
native code, this port extracts the identical bundle from the official x64 npm
package instead. The build therefore needs **no** lightningcss, Rolldown, cmake
or wasm toolchain.

## Patches

### `patches/opencode-2.6.7-loong64.patch`

- `packages/cli/script/build.ts` — loong64 target, sidecar loaders for OpenTUI,
  Parcel and FFF, iroh disabled, minify/splitting off for loong64. Also widens
  stack-position `u32` FFI arguments to `u64` for six OpenTUI symbols; Bun 1.4.0
  on loong64 misaligns 32-bit arguments that land in stack slots, which crashed
  Markdown rendering (`ot_markdown_read_leaf failed: InvalidArgument`).
  The native dependency versions are unchanged from 2.6.1 to 2.6.7, so the 2.6.7 patch applies cleanly with no changes. The symbol table and argument positions are unchanged in OpenTUI 0.9.18.
- `packages/cli/script/opencode-pty.ts` — allow loong64 and embed
  `OPENCODE_PTY_BIN`; PTY is optional if the helper is absent.
- `packages/cli/script/ripgrep.ts` — `OPENCODE_RIPGREP_PATH` embeds a locally
  built `rg` (upstream has no loong64 release asset).
- `packages/script/src/index.ts` — `OPENCODE_ALLOW_BUN_MISMATCH=1` skips the
  bun 1.4.4 check (we use 1.4.0).
- `script/native-arch.ts` — recognize LoongArch (ELF machine 258); only verify
  the main image for loong64.
- `packages/process-daemon/`
  - `src/ghostty/shim.c` + `build.rs` + `ffi.rs` + `mod.rs`: call
    `ghostty_formatter_terminal_new` through a Zig-compiled pointer-based shim.
    Rust and Zig disagree on the loong64 C ABI for the large formatter options
    struct; without the shim the formatter crashes or returns invalid values.
    Ghostty revision (`ab0b9da9…`) and formatter sources are unchanged
    through 2.6.7.
  - `src/ghostty/mod.rs`: guard zero-length `format_row`/`selection_text`.
  - `src/service.rs`: Ghostty scrollback capped at 10,000 lines; `format_rows`
    uses whole-screen `format(Plain)` instead of the crashing selection path;
    snapshots use plain text as the VT checkpoint.

There is no PWA patch any more: 2.6 serves the upstream bundle, which already
contains `sw.js` and the PWA manifest.

### `patches/opentui-0.9.18-loong64.patch`

- adds `loongarch64-linux-gnu.2.36` to `SUPPORTED_TARGETS`;
- defines `__loongarch_grlen=64` for translate-c (otherwise Zig's glibc
  `bits/wordsize.h` fails with `#error unsupported ABI`).

## Build

```sh
export PREFIX=$HOME/loong64-build
export PREFIX   # scripts/config.sh defaults to OPENCODE_VERSION=2.6.7

./scripts/00-fetch.sh
./scripts/05-install-deps.sh
./scripts/14-extract-web-bundle.sh
./scripts/12-build-parcel-watcher.sh
./scripts/13-build-ripgrep.sh
./scripts/10-build-opentui.sh
./scripts/20-build-fff.sh
./scripts/30-build-pty.sh
./scripts/40-build-opencode.sh
./scripts/50-package.sh
```

or simply `./build-all.sh`.

`05-install-deps.sh` runs `bun install`. On Debian loong64 this needs a working
`node` (node-gyp builds tree-sitter grammars) and node headers. The 3B6000
setup wraps node in `~/bin/ns-run`, which bind-mounts a minimal
`/usr/share/nodejs` into a user namespace; without it, Debian's externalized
builtins make `node` abort (`Cannot load externalized builtin ... undici`).
Set `npm_config_nodedir` to the matching node headers.

`14-extract-web-bundle.sh` downloads the official x64 npm package in parallel
byte ranges, verifies its npm sha512 (updated for 2.6.7), then locates the embedded archive in the
binary and brotli-decompresses every asset into `$OPENCODE_WEB_DIR`
(default `$PREFIX/deps/2.6.7/web`). The archive format is
`u32-le index-length | JSON index | brotli bodies`; see
`packages/cli/src/app-archive.ts`. If you prefer a source build of the Web UI,
build `packages/desktop/apps/web` for `wasm32-unknown-unknown` (needs
wasm-bindgen, Binaryen and pwsh) and point `OPENCODE_WEB_DIR` at
`packages/desktop/target/web`.

`12-build-parcel-watcher.sh` rebuilds the `@parcel/watcher` N-API addon with
`node-gyp`. The phorcys 1.18.15 `watcher.node` was linked against
`libnode.so.127`, which a plain Debian loong64 system does not have; without
this step the service logs `watcher backend not supported` and file watching is
disabled. The rebuilt addon has no libnode dependency.

`13-build-ripgrep.sh` builds ripgrep 16.0.0 without pcre2 and installs it at
`$OPENCODE_RIPGREP_PATH`; `40-build-opencode.sh` embeds it. The deb's ripgrep
dependency is removed (it depends on libc6, ca-certificates and libgcc-s1).

`30-build-pty.sh` builds `opencode-pty` 0.6.1. Ghostty pins
`ab0b9da9…`; pass `GHOSTTY_SOURCE_DIR` to reuse an existing checkout and avoid
fetching it again (3B6000 GitHub access is unreliable).

`40-build-opencode.sh` sets `OPENCODE_ALLOW_BUN_MISMATCH=1`,
`OPENCODE_WEB_DIR`, the three native sidecars and `OPENCODE_RIPGREP_PATH`, then
runs `bun .../script/build.ts --single --skip-install`. `build.ts` copies the
sidecars next to the executable and embeds ripgrep and the Web UI archive.

## Packaging

`50-package.sh` writes the deb, `tar.gz` and `tar.xz` into
`$PREFIX/out/2.6.7/`. The deb installs:

```
/usr/bin/opencode                 (exec wrapper)
/usr/lib/opencode/opencode
/usr/lib/opencode/libopentui.so
/usr/lib/opencode/parcel-watcher.node
/usr/lib/opencode/libfff_c.so
```

The sidecars must stay next to the executable: the patched bundles resolve
them from `path.dirname(process.execPath)`.
