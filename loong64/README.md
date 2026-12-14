# opencode for LoongArch64 (loong64)

Native LoongArch64 builds of [opencode](https://github.com/anomalyco/opencode),
plus the patches and scripts needed to reproduce them.

Based on the work in
[phorcys/opencode-loong64](https://github.com/phorcys/opencode-loong64) and
[phorcys/opentui-loong64](https://github.com/phorcys/opentui-loong64).

## Releases

| opencode | status | artifacts |
| --- | --- | --- |
| **2.5.1** | primary target | `opencode_2.5.1_loong64.deb`, `opencode-linux-loong64-2.5.1.tar.gz` |
| 1.18.15 | known-good baseline | `opencode_1.18.15_loong64.deb`, `opencode-linux-loong64-1.18.15.tar.gz` |

All binaries are native `ELF 64-bit LSB ... LoongArch` executables built on a
3B6000 (Loongson 3B6000, Debian forky/sid, la64v1.0).

## Install

```sh
# Debian package (installs /usr/bin/opencode and /usr/lib/opencode/*)
sudo dpkg -i opencode_2.5.1_loong64.deb

# or standalone
tar -xzf opencode-linux-loong64-2.5.1.tar.gz
./opencode --version
```

The standalone archive expects the four files to stay in the same directory:
`opencode`, `libopentui.so`, `parcel-watcher.node`, `libfff_c.so`.

`opencode` uses the system `rg` (ripgrep) for search, so install it:

```sh
sudo apt install ripgrep
```

## What works

- CLI / headless server (`opencode`, `opencode serve`, `opencode models`, ...)
- TUI, via a native `libopentui.so` built from OpenTUI 0.9.13
- File search, via a native `libfff_c.so` built from fff 0.10.5
- File watching, via a native `@parcel/watcher` 2.5.1 binding
- Shell execution / bash tool (uses `CrossSpawnSpawner`, not the PTY helper)

## Known limitations

These are deliberate degradations; see `docs/BUILD-loong64.md` for details.

- **Embedded web UI is disabled** (`--skip-web-ui`). It needs `lightningcss`,
  which has no linux-loong64 build.
- **Integrated terminal (persistent PTY) is not included.** `scripts/30-build-pty.sh`
  builds it from source, but Ghostty's Zig dependency fetch fails on this target
  (`HttpConnectionClosing`). The core bash tool still works.
- **iroh / machine-link is disabled** (`@number0/iroh` has no loong64 build).
- **No bundled ripgrep**: the runtime uses the system `rg`.
- `bun-pty`'s x64 prebuilds are still embedded inside the executable but are
  never loaded on loong64; opencode uses the separate `opencode-pty` helper.
- Built with bun 1.4.0 for loong64. opencode 2.5.1 asks for bun 1.4.4; the
  version check is relaxed with `OPENCODE_ALLOW_BUN_MISMATCH=1` (see the patch).

## Build

Everything is built on the target machine (native loong64). Requirements:

- Debian forky/sid (or any loong64 glibc distro) with `gcc`, `g++`, `make`,
  `python3`, `cargo`, `git`, `curl`, `zig` toolchain from the script
- `node` + `libnode-dev` for `bun install` (tree-sitter grammars)
- ~15 GB free disk, several GB RAM (the binary is ~310 MB)

```sh
./build-all.sh
```

Step-by-step instructions, versions and troubleshooting:
[docs/BUILD-loong64.md](docs/BUILD-loong64.md).