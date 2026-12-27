# opencode 2.6.1 LoongArch64: build notes and deltas from 2.5.1

The full 2.5.1 build/packaging experience (bun/WebKit, OpenTUI translate-c,
Ghostty ABI shim, scrollback, watcher libnode, ripgrep, packaging) still
applies: see [BUILD-EXPERIENCE.md](BUILD-EXPERIENCE.md). This document records
only what changed for **2.6.1** and the new problems hit on the 3B6000.

## 1. What changed upstream (2.5.1 → 2.6.1)

| Area | 2.5.1 | 2.6.1 |
| --- | --- | --- |
| TUI | OpenTUI 0.9.13 | OpenTUI **0.9.18** |
| PTY | `process-daemon` 0.6.0 | **0.6.1** (Ghostty pin unchanged: `ab0b9da9…`) |
| Web UI | `packages/app`, Vite 8 + Rolldown + Tailwind | removed; **Rune Rust/wasm32 bundle** in `packages/desktop/apps/web`, embedded as a brotli archive |
| Build script | `buildAppArchive` runs `bun run build` in `packages/app` | `buildAppArchive` reads `OPENCODE_WEB_DIR` (default `packages/desktop/target/web`) |
| fff / watcher / rg | 0.10.5 / 2.5.1 / 16.0.0 | unchanged (native binaries reusable) |
| bun requirement | 1.4.4 | 1.4.4 |

The `packages/cli/script/build.ts` diff between upstream 2.5.1 and 2.6.1 is
small: a new `--single` baseline filter, removal of `*.map` files next to the
binary, and a `files` field in the generated package.json. The loong64 patch
therefore ports with one conflict (where to write the sidecars), not a rewrite.

## 2. Getting the source without a 120 MB download

`codeload`/GitHub archive downloads from this network reset around 1–2 MB, and
the 2.6.1 source tree is ~289 MB raw. A **blobless partial clone plus sparse
checkout** worked reliably:

```sh
git clone --depth 1 --filter=blob:none --no-checkout --branch v2.6.1 \
  https://github.com/anomalyco/opencode.git opencode-2.6.1
cd opencode-2.6.1
git sparse-checkout set --no-cone '/*' \
  '!/packages/desktop/apps/' '!/packages/desktop/crates/' \
  '!/packages/desktop/features/' '!/services/site/src/' \
  '!/services/site/public/' '!/packages/ai/test/'
git checkout v2.6.1    # retry: lazy blob fetch can reset mid-way
```

Metadata is <1 MB; the first checkout fetches blobs for the included paths and
failed once with `RPC failed ... index-pack`, then succeeded on retry (already
fetched blobs are kept). The excluded desktop/site/test trees are ~188 MB of
the 289 MB and are not used by the CLI build; `packages/desktop` has no
`package.json` workspace, so `bun install` does not need them.

If you later want to build the Rune Web UI from source, add
`packages/desktop/apps/web`, `packages/desktop/crates` and
`packages/desktop/features` with `git sparse-checkout add`.

## 3. The Web UI: reuse the official Rune bundle

2.6's browser UI is Rust compiled to wasm32 plus JS glue. Building it needs:

- `rustup target add wasm32-unknown-unknown`;
- `wasm-bindgen-cli` at the exact `Cargo.lock` version;
- Binaryen `wasm-opt` (the helper only auto-downloads an x86_64 build);
- `pwsh` (the upstream build script is PowerShell);
- the whole `rune`/`opencode-desktop` Rust graph from git.

That is a large detour, and the output is **architecture-independent**: it is
the same `index.html` / `boot.js` / `app.js` / `app_bg.wasm` on every platform.
So this port extracts the bundle from the official
`@opencode/cli-linux-x64@2.6.1` npm package and feeds it to the loong64 build
via `OPENCODE_WEB_DIR`. This is what `scripts/14-extract-web-bundle.sh` does.

Archive format (`packages/cli/src/app-archive.ts`):

```
u32-le JSON length | JSON {path: [offset,length]} | concatenated brotli bodies
```

The embedded bytes live verbatim inside the Bun-compiled executable. Two
occurrences of `"app_bg.wasm"` exist in the x64 binary; only one is preceded by
a valid `u32` length and a JSON index containing `index.html`, `app.js` and
`app_bg.wasm`. Walking back from the key to the object's `{` and validating the
length/index reliably selects the real archive (198 files, 64.9 MiB
uncompressed, 19 MB brotli inside the CLI).

Reproducibility: the script checks the npm `sha512` of the x64 tarball
(`sha512-ipy8DEN77…`) before extracting. Serve check after the build:
`GET /` is 14476 bytes, `boot.js` 69403, `app.js` 195658, `app_bg.wasm`
27627040.

If the bundle is unavailable, `build.ts --skip-web-ui` still produces a working
headless CLI/TUI (no embedded Web UI).

## 4. bun install: the 170 MB `@ibm/plex` stall

`bun install` (even via the proxy) sat for ~40 minutes at
`Resolved, downloaded and extracted [16]`. `ss` showed a single stalled
connection, and `/proc/<pid>/fd` pointed at
`~/.bun/install/cache/.tmp/.../IBM-Plex-Sans-KR/...`, i.e. it was slowly
downloading `@ibm/plex@6.4.1` (170 MB compressed, 187 MB unpacked).

Workaround used here:

1. download the tarball with 24 parallel HTTP range requests (npm/Cloudflare
   supports ranges; a single connection was ~60 KB/s, 24 connections finished
   in ~2 minutes);
2. verify npm's `sha512`;
3. extract it to `~/.bun/install/cache/@ibm/plex@6.4.1@@@1` (bun's cache entry
   is just the extracted package, `@@@1` suffix included);
4. rerun `bun install`; it completed in seconds.

The same trick works for any large package bun stalls on. Note that
`bun install` must run under the `ns-run` wrapper on this Debian loong64
install: without the `/usr/share/nodejs` bind mount, the `esbuild` postinstall
aborts with `Cannot load externalized builtin: internal/deps/undici/undici`.

Bun still skips `@ff-labs/fff-bun` because its `package.json` advertises
`cpu: ["x64","arm64"]`; install it manually as in 2.5.1
(`scripts/40-build-opencode.sh` does it).

## 5. OpenTUI 0.9.18

- The 0.9.13 loong64 patch applies cleanly (target list + three
  `__loongarch_grlen=64` defines).
- Built with `zig build -Doptimize=ReleaseFast -Dvideo=false`, output 33 MB.
- `chunk-bun-*.js` still contains
  `async function resolveNativeLibraryPath() { const asset = ... }` (the
  loong64 branch is injected before the asset lookup), the
  `pointerSize` line, and `bun.toArrayBuffer(toBunPointer…, offset, length)`.
- All six widened FFI symbols exist with the same argument arrays, so the
  `u32 → u64` positions `[8,11]`, `[8]`, … are unchanged:
  `ot_markdown_read_leaf`, `ot_edit_buffer_get_range`,
  `ot_text_buffer_replace_styled_batch`, `ot_embedded_terminal_encode_key`,
  `ot_session_input_feed`, `ot_buffer_draw_grayscale`.
- Runtime check: TUI under `script -qec ... --standalone` renders and stays up.

## 6. process-daemon 0.6.1

`build.rs`, `src/ghostty/ffi.rs`, `src/ghostty/mod.rs` and the Ghostty pin are
byte-identical to 2.5.1. Only `src/service.rs` gained
`release_finished()`/thread-join code, so the existing patch hunks apply with
one context shift. Reuse an existing Ghostty checkout with
`GHOSTTY_SOURCE_DIR=...` to avoid a GitHub fetch.

## 7. build.ts port (the only real conflict)

The 2.5.1 patch applied with `git apply --reject`; one hunk was rejected:
2.6.1 computes `executableName`/`binDir` before `NativeArch.verify`. The
sidecar write block was inserted before `verifySimulationGraph`, and
`NativeArch.verify` is called with `binDir/executableName`. Everything else
(loong64 target entry, sidecar plugins, iroh `undefined`, `minify`/`splitting`
off, ripgrep and PTY changes) applied unchanged.

## 8. Reused loong64 binaries

Because fff 0.10.5, `@parcel/watcher` 2.5.1 and ripgrep 16.0.0 did not change,
the 2.5.1 loong64 builds are reused as-is:

- `libfff_c.so` (9.9 MB)
- `parcel-watcher.node` (670 KB, no libnode dependency)
- `rg` 16.0.0 (5.0 MB, `-pcre2`, sha256 `b23093e0…`)

Only `libopentui.so` (0.9.18) and `opencode-pty` (0.6.1) were rebuilt.

## 9. Verification recipe

```sh
BIN=.../dist/cli-linux-loong64/bin/opencode
$BIN --version                      # opencode v2.6.1
strings $BIN | grep b23093e0…       # embedded ripgrep
$BIN serve --port 5983 --print-logs # get "server password"
curl -u opencode:<pw> http://127.0.0.1:5983/            # 200, 14476 bytes
curl -u opencode:<pw> http://127.0.0.1:5983/app_bg.wasm # 200, 27627040 bytes
# POST /api/session, then POST /api/experimental/session/:id/terminal,
# GET /api/experimental/persistent-pty/:id/snapshot  -> "OC>"
# watcher: createWrapper(require(parcel-watcher.node)).subscribe(dir, cb);
#          write a file -> "create:<path>"
```

Observed: version, Web UI, assets, PTY snapshot, watcher `create` event and
embedded rg all pass; server log has no `watcher backend not supported`.

## 10. Pitfalls specific to 2.6.1

- Do not try to run the old `scripts/15/16/17` (lightningcss/Rolldown): 2.6 no
  longer runs Vite for the CLI. Those scripts were removed from `build-all.sh`.
- `bun install` needs `ns-run` (Debian externalized builtins) and a proxy for
  large packages on this network.
- `@ibm/plex` is a 170 MB font package pulled by the workspace; it is the most
  likely place for `bun install` to appear hung.
- The archive JSON start is 4 bytes after a `u32` length; searching for
  `"app_bg.wasm"` is safe only if you validate the length and index (the binary
  contains a second, unrelated occurrence).
- OpenTUI 0.9.18's chunk still needs `splitting: false` and `minify: false` on
  loong64; `--single` target selection now has a baseline filter, but a
  loong64 entry with no `avx2` field still matches.
