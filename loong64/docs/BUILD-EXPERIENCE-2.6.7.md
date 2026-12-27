# opencode 2.6.7 LoongArch64: build notes and deltas from 2.6.1

The 2.5.1 and 2.6.1 build notes remain valid for the native toolchain details:
see [BUILD-EXPERIENCE.md](BUILD-EXPERIENCE.md) and
[BUILD-EXPERIENCE-2.6.1.md](BUILD-EXPERIENCE-2.6.1.md). This document records
only the upgrade to **2.6.7**.

## 1. Upstream delta (2.6.1 → 2.6.7)

The native dependency versions did not change:

| Area | 2.6.1 | 2.6.7 |
| --- | --- | --- |
| opencode | 2.6.1 | **2.6.7** |
| TUI | OpenTUI 0.9.18 | OpenTUI 0.9.18 (unchanged) |
| PTY | `process-daemon` 0.6.1, Ghostty `ab0b9da9…` | unchanged |
| fff | 0.10.5 | unchanged |
| @parcel/watcher | 2.5.1 | unchanged |
| ripgrep | 16.0.0 | unchanged |
| Web UI | 2.6.1 Rune bundle | **2.6.7 Rune bundle** |
| bun requirement | 1.4.4 | 1.4.4 (still relaxed for bun 1.4.0) |

Upstream changed application code and release assets, not the native module
sources used by this port. Therefore the existing native libraries built on
the 3B6000 for 2.6.1 remain valid for 2.6.7, and only the CLI bundle and the
Web UI archive need rebuilding.

## 2. Source download and upload

The 2.6.7 source was cloned on the local workstation through the local HTTP
proxy, then uploaded to the 3B6000:

```sh
export https_proxy=http://127.0.0.1:7890 http_proxy=http://127.0.0.1:7890
git clone --depth 1 --filter=blob:none --no-checkout --branch v2.6.7 \
  https://github.com/anomalyco/opencode.git opencode-src-2.6.7
cd opencode-src-2.6.7
git sparse-checkout set --no-cone '/*' \
  '!/packages/desktop/apps/' '!/packages/desktop/crates/' \
  '!/packages/desktop/features/' '!/services/site/src/' \
  '!/services/site/public/' '!/packages/ai/test/'
git checkout v2.6.7
git apply ../opencode-loong64-2.6.7/patches/opencode-2.6.7-loong64.patch
rsync -a --delete --exclude=.git ./ 3B6000:/data/code/opencode-2.6.7/
```

The patch applied cleanly to v2.6.7 with no conflicts (only the pre-existing
trailing blank line in `tests.rs` triggered a whitespace warning).

## 3. Web UI bundle

`scripts/14-extract-web-bundle.sh` was updated for the 2.6.7 npm package:

- integrity: `sha512-4pfpm0qmYurFPWJe30ev/hw6BTub0mgdLkBgqukTsQxwOh/DIF0erJsB0mSbT6VSMJS8i/ZyHlMOQVAvSfbvRA==`
- the archive layout is still `u32-le index length | JSON index | brotli
  bodies`; extraction produced 286 files (58.4 MiB) including `index.html`,
  `boot.js`, `app.js`, `app_bg.wasm` and PWA assets
- fixed `Content-Range` parsing: `split($2, a, "/")` split the word `bytes`,
  not the range; use `split($0, a, "/")` and take the last non-empty line.
  This also makes extraction work through an HTTP proxy, whose CONNECT response
  adds an extra status line before the real response headers.

The extracted bundle was uploaded to
`/data/code/opencode-builds/2.6.7/web` and passed to the build via
`OPENCODE_WEB_DIR`.

## 4. Build on the 3B6000

`bun install` was run fresh against the v2.6.7 lockfile on the 3B6000
(1881 packages installed, ~21 s). The build used the same bun 1.4.0,
node headers and native libraries from 2.6.1:

```sh
cd /data/code/opencode-2.6.7
export PATH="$HOME/.bun/bin:$HOME/bin:$PATH"
export OPENCODE_ALLOW_BUN_MISMATCH=1 OPENCODE_CHANNEL=latest OPENCODE_VERSION=2.6.7
export OPENCODE_WEB_DIR=/data/code/opencode-builds/2.6.7/web
export OPENTUI_LOONG64_LIB=/data/code/opencode-native/2.6.1/libopentui.so
export PARCEL_WATCHER_LOONG64_NODE=/data/code/opencode-native/2.6.1/parcel-watcher.node
export FFF_LOONG64_LIB=/data/code/opencode-native/2.6.1/libfff_c.so
export OPENCODE_PTY_BIN=/data/code/opencode-native/2.6.1/opencode-pty
export OPENCODE_RIPGREP_PATH=/data/code/opencode-native/2.6.1/rg
bun run ./packages/cli/script/build.ts --single --skip-install
```

The result is a 350 MB Bun executable plus the same four sidecars. Packaging
used `scripts/pack-deb.sh` and `scripts/pack-standalone.sh`; the `.tar.gz` was
split into 90 MiB + 32 MiB parts for branch storage, while the `.tar.xz` is a
single 84 MB file.

## 5. Verification

| Check | Result |
| --- | --- |
| deb payload `--version` | `opencode v2.6.7` |
| standalone `--version` | `opencode v2.6.7` |
| TUI under pty | renders and stays alive; status bar shows 2.6.7 |
| `opencode serve` | listens, serves Web UI |
| Web UI | `/` 200 (12569 bytes), `boot.js` 200 (59213), `chunk-loader.js` 200 (24130), `app.js` 200 (148642), `app_bg.wasm` 200 (29444128) |
| Persistent PTY | create + snapshot returns `OC> `, cursor (4, 0) |
| File watcher | `fs.watch` 204; logs show inotify/node backend |
| File search | `fs.find` finds `hello.txt` |
| Embedded ripgrep | sha256 `b23093e0…` present in the binary |
| deb control | Version 2.6.7, Architecture loong64, Depends libc6/ca-certificates/libgcc-s1 |

## 6. Notes carried over from 2.6.1

- bun 1.4.0 instead of required 1.4.4; the version check is relaxed.
- iroh / machine-link disabled.
- Plain-text PTY checkpoints and 10,000-line scrollback cap.
- OpenTUI built with `-Dvideo=false`.
- Do not use `opencode upgrade`; there is no loong64 update feed.
