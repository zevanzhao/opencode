opencode 2.6.1 for LoongArch64 (loong64)
=======================================

Native loong64 build produced on a Loongson 3B6000 (Debian forky/sid,
la64v1.0, glibc).

Included
--------
- TUI: OpenTUI 0.9.18 built from source (with the loong64 Zig/Bun FFI fixes)
- Integrated terminal: opencode-pty 0.6.1 (Ghostty VT) built from source
- Web UI: the official 2.6.1 Rune (Rust/wasm32) bundle, embedded; wasm/js/html
  are architecture-independent and were extracted from the verified
  @opencode/cli-linux-x64@2.6.1 npm package
- File search: fff 0.10.5 native library
- File watching: rebuilt @parcel/watcher 2.5.1 binding (no libnode dependency)
- Embedded ripgrep 16.0.0 (built without pcre2)

Artifacts
---------
- opencode_2.6.1_loong64.deb
- opencode-linux-loong64-2.6.1.tar.gz (split into .part-aa/.part-ab for the
  branch; the Release can carry the unsplit file)
- opencode-linux-loong64-2.6.1.tar.xz

The deb depends only on libc6 (>= 2.38), ca-certificates and libgcc-s1.

Limitations
-----------
- Built with bun 1.4.0 while 2.6.1 asks for 1.4.4 (the version check is
  relaxed); bun 1.4.4 needs a WebKit revision that has no loong64 prebuilt.
- iroh / machine-link is disabled (no loong64 binding).
- PTY snapshots use a plain-text checkpoint (SGR styles are not replayed);
  scrollback is capped at 10,000 lines.
- OpenTUI is built without FFmpeg (no video/audio terminal features).
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.
