# opencode for LoongArch64 (loong64)

Native LoongArch64 builds of [opencode](https://github.com/anomalyco/opencode),
plus the patches and scripts needed to reproduce them.

Based on the work in
[phorcys/opencode-loong64](https://github.com/phorcys/opencode-loong64) and
[phorcys/opentui-loong64](https://github.com/phorcys/opentui-loong64).

## Releases

| opencode | status | artifacts |
| --- | --- | --- |
| **2.5.1** | TUI + PTY + Web UI + embedded rg | `opencode_2.5.1_loong64.deb`, `opencode-linux-loong64-2.5.1.tar.gz` (and `.tar.xz`) |
| 1.18.15 | known-good baseline | `opencode_1.18.15_loong64.deb`, `opencode-linux-loong64-1.18.15.tar.gz` |

All binaries are native `ELF 64-bit LSB ... LoongArch` executables built on a
3B6000 (Loongson 3B6000, Debian forky/sid, la64v1.0).

GitHub limits a single file in a normal branch to 100 MiB, so the 122 MB
`tar.gz` is published as 90 MiB + 32 MiB parts (reassemble with `cat`) and as a
single 86 MB `.tar.xz`. A GitHub Release may also carry the unsplit `.tar.gz`.

## Install

```sh
# Debian package (installs /usr/bin/opencode and /usr/lib/opencode/*)
sudo dpkg -i opencode_2.5.1_loong64.deb

# or standalone
tar -xzf opencode-linux-loong64-2.5.1.tar.gz   # or: tar -xJf ...tar.xz
./opencode --version
```

The standalone archive expects the four files in the same directory:
`opencode`, `libopentui.so`, `parcel-watcher.node`, `libfff_c.so`.

ripgrep 16.0.0 is embedded in the binary; no external `rg` package is
required. The runtime still prefers a system `rg` if one is installed.

## What works

- CLI / headless server (`opencode`, `opencode serve`, `opencode web`, ...)
- TUI, via a native `libopentui.so` built from OpenTUI 0.9.13
- Integrated terminal, via `opencode-pty` (Ghostty VT) built from source
- Embedded Web UI (Vite 8 + Rolldown + Tailwind 4.3.3)
- File search, via a native `libfff_c.so` built from fff 0.10.5
- File watching, via a rebuilt `@parcel/watcher` 2.5.1 binding (no libnode dependency)
- Embedded ripgrep 16.0.0 (built without pcre2; `-pcre2`), no system rg needed
- Shell execution / bash tool (`CrossSpawnSpawner`)

## Known limitations

- **Service worker (PWA) is disabled** (`OPENCODE_NO_PWA=1`). Workbox runs before
  Rolldown writes its output, so the precache manifest is empty. The service
  worker registration is also disabled; the Web UI works online, but offline
  install/PWA caching is missing.
- **iroh / machine-link is disabled** (`@number0/iroh` has no loong64 build).
- **bun is 1.4.0, not 1.4.4**: bun 1.4.4/1.4.5 require WebKit `d6375c72`, but
  only `c9ad5813` loong64 WebKit prebuilts exist. The version check is relaxed;
  no runtime failure is known.
- Ghostty VT's **VT-format checkpoint** still crashes on loong64, so terminal
  snapshots use plain text as the checkpoint. The visible screen and cursor are
  preserved; SGR styles are not replayed on reattach.
- Ghostty's scrollback is capped at 10,000 lines (the 2M replay buffer is
  unchanged); formatting a 2M-line scrollback exhausts memory on this build.
- `bun-pty`'s x64 prebuilds are embedded but never loaded; opencode uses
  `opencode-pty`.
- OpenTUI is built with `-Dvideo=false` (no FFmpeg): image decoding works,
  video/audio terminal features do not.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.
  Install from the deb/tar.
- Built with bun 1.4.0 for loong64; see the bun limitation above.

## Build

Everything is built on the target machine (native loong64). Requirements:

- Debian forky/sid (or similar loong64 glibc distro), `gcc`, `g++`, `make`,
  `python3`, `cargo`, `git`, `curl`, `node` + `libnode-dev`
- ~20 GB free disk, several GB RAM (the final binary is ~343 MB)

```sh
./build-all.sh
```

Step-by-step instructions, exact versions, native-module builds (OpenTUI,
Ghostty, fff, lightningcss, Rolldown) and troubleshooting:
[docs/BUILD-loong64.md](docs/BUILD-loong64.md).

完整构建/打包经验与踩坑记录：
[docs/BUILD-EXPERIENCE.md](docs/BUILD-EXPERIENCE.md)。