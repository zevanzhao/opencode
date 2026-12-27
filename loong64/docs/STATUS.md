# Build status

Built on 2026-12-27 on a Loongson 3B6000:

- Debian forky/sid, 24 CPUs
- `la64v1.0`, glibc
- bun 1.4.0 (la64v1.0), Zig 0.17.1 (OpenTUI 0.9.18), Zig 0.16.0 (Ghostty)
- Rust 1.99.1
- opencode source `v2.6.7` (`e78283a`, release v2.6.7)

## Verification

| Check | Result |
| --- | --- |
| `opencode --version` (deb payload) | `opencode v2.6.7` |
| `opencode --version` (standalone tar) | `opencode v2.6.7` |
| TUI under a pty | renders (`OpenCode ... 2.6.7`); process stays up |
| `opencode serve` | listens and serves the web UI |
| Embedded Web UI (`GET /`) | `200`, 12569 bytes |
| Web UI assets | `boot.js` 200 (59213), `chunk-loader.js` 200 (24130), `app.js` 200 (148642), `app_bg.wasm` 200 (29444128) |
| Persistent PTY create + snapshot | snapshot text `OC> `, cursor `(4, 0)` |
| File watcher | `fs.watch` -> 204; logs `watcher started ... backend=inotify/node`; no `watcher backend not supported` |
| File search | `fs.find` finds `hello.txt` |
| Embedded ripgrep | ripgrep 16.0.0 sha256 `b23093e0...` present in the binary |
| `deb` after `dpkg-deb -x` | `opencode v2.6.7`; Depends `libc6 (>= 2.38), ca-certificates, libgcc-s1` |

## Artifacts (SHA-256)

```
0973dfdabac4c584f54efc343b6fc7bf3a3b826b48df664780994c4b2c7fdbc6  opencode_2.6.7_loong64.deb                   (87866920 bytes)
d4fca37d5f7000110a8b783436a755aacd51fe0ed9f1ae1501f70f194cf5c038  opencode-linux-loong64-2.6.7.tar.gz          (127276386 bytes)
9a95ab539f21cc2ad104e2df0783d96cf38958c13b7f523958bfe2f6b7cfda73  opencode-linux-loong64-2.6.7.tar.xz          (87878364 bytes)
4ebeba95e2d8cfd77b12eef14087994884c59046b54232fdaf334f6a58e60a9c  opencode-linux-loong64-2.6.7.tar.gz.part-aa  (94371840 bytes)
9b17b79603ace18e96eaea645baf3fc004bef47e332cb3a299f371fd1ea832f9  opencode-linux-loong64-2.6.7.tar.gz.part-ab  (32904546 bytes)
```

The deb depends on `libc6`, `ca-certificates` and `libgcc-s1` only (ripgrep is
embedded).

## Delta from 2.6.1

- Upstream target is `v2.6.7`, the latest stable release as of 2026-12-27.
- Native dependency versions are unchanged: OpenTUI 0.9.18, `process-daemon`
  0.6.1 (Ghostty `ab0b9da9…`), fff 0.10.5, `@parcel/watcher` 2.5.1 and ripgrep
  16.0.0. The loong64 patches apply cleanly to v2.6.7 without edits.
- The Web UI is the verified official `@opencode/cli-linux-x64@2.6.7` Rune
  bundle (286 files, 58.4 MiB uncompressed). `14-extract-web-bundle.sh` was
  updated for its npm sha512 and fixed `Content-Range` parsing for proxies.
- bun requirement remains 1.4.4; the build still uses 1.4.0 with
  `OPENCODE_ALLOW_BUN_MISMATCH=1`.
- Source and the extracted Web UI bundle were prepared locally through an HTTP
  proxy and uploaded to the 3B6000; compilation, packaging and verification
  were done on the 3B6000.

## Remaining limitations

- bun 1.4.0 instead of 1.4.4 (WebKit `d6375c72` has no loong64 prebuilt).
- iroh / machine-link is disabled.
- Terminal snapshots use a plain-text checkpoint, so SGR styles are not
  replayed after reattach; visible text and cursor are preserved.
- Ghostty scrollback is capped at 10,000 lines.
- `format_rows` uses whole-screen `format(Plain)`; row/soft-wrap semantics may
  differ from upstream.
- OpenTUI is built with `-Dvideo=false` (no FFmpeg): image decoding works,
  video/audio terminal features do not.
- The Web UI is the official architecture-independent Rune bundle, not a local
  wasm rebuild.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.
