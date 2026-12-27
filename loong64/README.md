# opencode for LoongArch64 (loong64)

Native LoongArch64 builds of [opencode](https://github.com/anomalyco/opencode),
plus the patches and scripts needed to reproduce them.

Based on the work in
[phorcys/opencode-loong64](https://github.com/phorcys/opencode-loong64) and
[phorcys/opentui-loong64](https://github.com/phorcys/opentui-loong64).

## Releases

| opencode | status | artifacts |
| --- | --- | --- |
| **2.6.7** | latest stable; TUI + PTY + Web UI + embedded rg | `opencode_2.6.7_loong64.deb`, `opencode-linux-loong64-2.6.7.tar.gz` (and `.tar.xz`) |
| 2.6.1 | previous release | `opencode_2.6.1_loong64.deb`, `opencode-linux-loong64-2.6.1.tar.gz` (and `.tar.xz`) |
| 2.5.1 | previous release | `opencode_2.5.1_loong64.deb`, `opencode-linux-loong64-2.5.1.tar.gz` (and `.tar.xz`) |
| 1.18.15 | known-good baseline | `opencode_1.18.15_loong64.deb`, `opencode-linux-loong64-1.18.15.tar.gz` |

All binaries are native `ELF 64-bit LSB ... LoongArch` executables built on a
3B6000 (Loongson 3B6000, Debian forky/sid, la64v1.0).

GitHub limits a single file in a normal branch to 100 MiB, so the 121 MiB
`tar.gz` is published as 90 MiB + 32 MiB parts (reassemble with `cat`) and as a
single 84 MB `.tar.xz`. A GitHub Release may also carry the unsplit `.tar.gz`.

## Install

```sh
# Debian package (installs /usr/bin/opencode and /usr/lib/opencode/*)
sudo dpkg -i opencode_2.6.7_loong64.deb

# or standalone
tar -xzf opencode-linux-loong64-2.6.7.tar.gz   # or: tar -xJf ...tar.xz
./opencode --version
```

The standalone archive expects the four files in the same directory:
`opencode`, `libopentui.so`, `parcel-watcher.node`, `libfff_c.so`.

ripgrep 16.0.0 is embedded in the binary; no external `rg` package is
required. The runtime still prefers a system `rg` if one is installed.

## What works

- CLI / headless server (`opencode`, `opencode serve`, `opencode web`, ...)
- TUI, via a native `libopentui.so` built from OpenTUI 0.9.18
- Markdown/code-block rendering (with the loong64 Bun FFI stack-argument fix)
- Integrated terminal, via `opencode-pty` 0.6.1 (Ghostty VT) built from source
- Embedded Web UI: the official 2.6.7 Rune (Rust/wasm32) bundle, which is
  architecture-independent, embedded at build time
- File search, via a native `libfff_c.so` built from fff 0.10.5
- File watching, via a rebuilt `@parcel/watcher` 2.5.1 binding (no libnode dependency)
- Embedded ripgrep 16.0.0 (built without pcre2; `-pcre2`), no system rg needed
- Shell execution / bash tool (`CrossSpawnSpawner`)

## Known limitations

- **bun is 1.4.0, not 1.4.4**: bun 1.4.4/1.4.5 require WebKit `d6375c72`, but
  only `c9ad5813` loong64 WebKit prebuilts exist. The version check is relaxed;
  no runtime failure is known.
- **iroh / machine-link is disabled** (`@number0/iroh` has no loong64 build).
- Terminal snapshots use a plain-text checkpoint, so SGR styles are not
  replayed after reattach; visible text and cursor are preserved.
- Ghostty scrollback is capped at 10,000 lines.
- OpenTUI is built with `-Dvideo=false` (no FFmpeg): image decoding works,
  video/audio terminal features do not.
- The Web UI bundle is taken from the official linux-x64 npm package
  (`@opencode/cli-linux-x64@2.6.7`). It contains only JS/wasm/html/fonts, so it
  is identical on loong64; it is not rebuilt locally with wasm-bindgen.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.

## Build

Step-by-step instructions, exact versions, native-module builds (OpenTUI,
Ghostty, fff, parcel watcher) and troubleshooting:
[docs/BUILD-loong64.md](docs/BUILD-loong64.md).

Full build/packaging lessons from the 2.5.1 port (still relevant for the native
modules), the 2.6.1 delta, and the 2.6.7 upgrade notes:
[docs/BUILD-EXPERIENCE.md](docs/BUILD-EXPERIENCE.md),
[docs/BUILD-EXPERIENCE-2.6.1.md](docs/BUILD-EXPERIENCE-2.6.1.md),
[docs/BUILD-EXPERIENCE-2.6.7.md](docs/BUILD-EXPERIENCE-2.6.7.md).

Build results and checksums: [docs/STATUS.md](docs/STATUS.md).
