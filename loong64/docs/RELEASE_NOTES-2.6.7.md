opencode 2.6.7 for LoongArch64 (loong64)
=======================================

Native loong64 build produced on a Loongson 3B6000 (Debian forky/sid,
la64v1.0, glibc).

This release upgrades the LoongArch64 port from 2.6.1 to the latest stable
upstream version, 2.6.7 (tag v2.6.7).

Included
--------
- TUI: OpenTUI 0.9.18 built from source (with the loong64 Zig/Bun FFI fixes)
- Integrated terminal: opencode-pty 0.6.1 (Ghostty VT) built from source
- Web UI: the official 2.6.7 Rune (Rust/wasm32) bundle, embedded; wasm/js/html
  are architecture-independent and were extracted from the verified
  @opencode/cli-linux-x64@2.6.7 npm package
- File search: fff 0.10.5 native library
- File watching: rebuilt @parcel/watcher 2.5.1 binding (no libnode dependency)
- Embedded ripgrep 16.0.0 (built without pcre2)

Artifacts
---------
- opencode_2.6.7_loong64.deb
- opencode-linux-loong64-2.6.7.tar.gz (split into .part-aa/.part-ab for the
  branch; the Release can carry the unsplit file)
- opencode-linux-loong64-2.6.7.tar.xz
- SHA256SUMS

SHA-256
  0973dfdabac4c584f54efc343b6fc7bf3a3b826b48df664780994c4b2c7fdbc6  opencode_2.6.7_loong64.deb
  d4fca37d5f7000110a8b783436a755aacd51fe0ed9f1ae1501f70f194cf5c038  opencode-linux-loong64-2.6.7.tar.gz
  9a95ab539f21cc2ad104e2df0783d96cf38958c13b7f523958bfe2f6b7cfda73  opencode-linux-loong64-2.6.7.tar.xz

The deb depends only on libc6 (>= 2.38), ca-certificates and libgcc-s1.

Upstream changes since 2.6.1
----------------------------
- 2.6.3/2.6.4: Web UI auth and crash fixes, broader browser support, restored
  Desktop session/sidebar features, GUI plugin SDK expansions
- 2.6.5: configurable prompt shortcuts, project sidebar actions, file preview
  improvements, Gemini Helium default
- 2.6.6: GUI plugins on Web/remote servers, refined sidebar headers, media
  panel infinite scroll
- 2.6.7: Persistent mode on more models, session export as Markdown/JSON,
  inline HTML previews, screen-reader mode, Azure OpenAI/Vertex AI decision()
  support and other core fixes

LoongArch64 status
------------------
- Upstream native dependency versions are unchanged from 2.6.1: OpenTUI
  0.9.18, opencode-pty 0.6.1, Ghostty ab0b9da9, fff 0.10.5, @parcel/watcher
  2.5.1 and ripgrep 16.0.0. The existing loong64 patches apply cleanly to
  v2.6.7 with no code changes.
- Built with bun 1.4.0 while 2.6.7 asks for 1.4.4 (the version check is
  relaxed); bun 1.4.4 needs a WebKit revision that has no loong64 prebuilt.
- iroh / machine-link is disabled (no loong64 binding).
- PTY snapshots use a plain-text checkpoint (SGR styles are not replayed);
  scrollback is capped at 10,000 lines.
- OpenTUI is built without FFmpeg (no video/audio terminal features).
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.

Verified
--------
- `opencode --version` -> `opencode v2.6.7` from both the unpacked deb payload
  and the standalone tar archive
- TUI renders under a pty (`OpenCode ... 2.6.7`) and stays alive
- `opencode serve` listens; Web UI `GET /` -> 200 (12569 bytes), boot.js 200
  (59213), chunk-loader.js 200 (24130), app.js 200 (148642), app_bg.wasm 200
  (29444128)
- Persistent PTY create + snapshot -> `OC> `, cursor (4, 0)
- File watcher -> `fs.watch` 204, watcher started with inotify/node backend
- File search -> `fs.find` finds `hello.txt`
- Embedded ripgrep 16.0.0 sha256 present in the binary

Source, patches and build docs:
https://github.com/zevanzhao/opencode/tree/loong64-2.6.7/loong64
