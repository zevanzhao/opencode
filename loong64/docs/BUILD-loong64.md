# Building opencode 2.5.1 for LoongArch64

This document describes how the 2.5.1 loong64 artifacts were produced on a
Loongson 3B6000 running Debian forky/sid (la64v1.0, glibc).

## Component matrix

| Component | Version | Source | Why |
| --- | --- | --- | --- |
| bun | 1.4.0 (la64v1.0) | `phorcys/bun-loong64` release | no upstream loong64 build |
| Zig | 0.17.1 | ziglang.org `loongarch64-linux` | OpenTUI 0.9.13 `.zig-version` |
| Zig | 0.16.0 | ziglang.org `loongarch64-linux` | Ghostty requires 0.16.0 |
| opencode | 2.5.1 | `anomalyco/opencode` | target |
| OpenTUI | 0.9.13 | `anomalyco/opentui` | TUI native library |
| fff | 0.10.5 | `dmtrKovalenko/fff` | file search native library |
| opencode-pty | 0.6.0 | `packages/process-daemon` | persistent terminal |
| @parcel/watcher | 2.5.1 | phorcys 1.18.15 release | loong64 `watcher.node` |

## Patches

### `patches/opencode-2.5.1-loong64.patch`

- `packages/cli/script/build.ts`
  - adds `linux/loong64` to `allTargets`;
  - disables minify/splitting for loong64 (same as the 1.18.15 fork);
  - removes the `@number0/iroh-*` dependency for loong64;
  - patches the bundled `@opentui/core` loader to resolve
    `libopentui.so` next to the executable;
  - patches `bun.toArrayBuffer` handling, which returns an `Error` object
    instead of throwing on loong64;
  - patches the fff loader to use a `libfff_c.so` sidecar;
  - patches the Parcel watcher loader to use a `parcel-watcher.node` sidecar;
  - copies all three sidecars into `dist/cli-linux-loong64/bin`.
- `packages/cli/script/opencode-pty.ts`
  - allows `loong64` and embeds `OPENCODE_PTY_BIN`; without it the PTY is
    disabled and the build still succeeds.
- `packages/script/src/index.ts`
  - skips the bun version check when `OPENCODE_ALLOW_BUN_MISMATCH=1`.
- `script/native-arch.ts`
  - recognizes ELF machine 258 (LoongArch) and only verifies the main image for
    loong64 (cross-platform helper libraries may be embedded).

### `patches/opentui-0.9.13-loong64.patch`

- adds `loongarch64-linux-gnu.2.36` to `SUPPORTED_TARGETS` in
  `packages/native/build.zig`;
- defines `__loongarch_grlen=64` for the translate-c steps, otherwise Zig's
  glibc `bits/wordsize.h` fails with `#error unsupported ABI`.

## Manual build

```sh
export PREFIX=$HOME/loong64-build
./scripts/00-fetch.sh        # toolchain, sources, parcel binding, patches
./scripts/05-install-deps.sh # bun install (needs node + libnode-dev)
./scripts/10-build-opentui.sh
./scripts/20-build-fff.sh
./scripts/30-build-pty.sh   # optional; see the PTY note below
./scripts/40-build-opencode.sh
./scripts/50-package.sh
```

Artifacts land in `$PREFIX/out/2.5.1/`.

## Why the extra sidecars?

`bun build --compile` produces a single executable, but the loong64 native
libraries cannot be loaded from bun's virtual `$bunfs` filesystem. The build
therefore writes `libopentui.so`, `parcel-watcher.node` and `libfff_c.so` next
to the executable and patches each loader to resolve
`path.dirname(process.execPath)`.

## Debian node quirk (only needed if node is missing)

Debian's `node` externalizes built-in modules to `/usr/share/nodejs` and the
path is compiled in. If you copy `node` and `libnode.so.*` to another machine
without that directory, node aborts with:

```
Cannot load externalized builtin: "internal/deps/undici/undici:...".
```

Workaround: bind-mount a minimal tree over `/usr/share/nodejs` inside a user +
mount namespace:

```sh
unshare -rm bash -c '
  mkdir -p /tmp/.ushare-orig
  mount --bind /usr/share /tmp/.ushare-orig
  mount -t tmpfs tmpfs /usr/share
  for e in /tmp/.ushare-orig/*; do ln -s "$e" "/usr/share/$(basename "$e")"; done
  rm -f /usr/share/nodejs; mkdir -p /usr/share/nodejs
  mount --bind "$HOME/node-share-min/nodejs" /usr/share/nodejs
  exec "$@"
' bash node -e 'console.log(process.version)'
```

The minimal tree needs `undici/undici-fetch.js`, `acorn/dist/acorn.js` and
`acorn-walk/dist/walk.js` copied from a machine where Debian's node works.

## Troubleshooting

- **`target loongarch64-linux-gnu.2.36` / `unsupported ABI` during OpenTUI
  build** — apply the `__loongarch_grlen` macro from the OpenTUI patch.
- **Ghostty build: `no field named 'build_root'` or `does not meet the required
  build version of v0.16.0`** — use Zig 0.16.0 for `30-build-pty.sh`, not 0.17.1.
- **Ghostty build: `invalid HTTP response: HttpConnectionClosing`** — Zig 0.16.0
  fails to fetch some nested dependencies (`arocc`, `zigimg`) through this
  network path. The 2.5.1 artifacts therefore ship without the persistent PTY;
  this only removes the integrated terminal tab, not the bash tool. The build
  script disables PTY automatically when `opencode-pty` is absent.
- **`bun-linux-loong64` compile target** — supported by bun 1.4.0. Verified with
  `bun build --compile --target=bun-linux-loong64`.
- **`@ff-labs/fff-bun` missing after `bun install`** — its `package.json` lists
  `cpu: ["x64", "arm64"]`, so bun skips it on loong64. `40-build-opencode.sh`
  installs it manually.
- **Native arch verification fails on embedded x64 libraries** — the loong64
  patch only checks the main executable image.

## Verification

```sh
packages/cli/dist/cli-linux-loong64/bin/opencode --version
packages/cli/dist/cli-linux-loong64/bin/opencode models | head
timeout 5 script -qec './opencode --standalone' /dev/null   # TUI smoke test
timeout 5 ./opencode serve --port 5999                      # server smoke test
```