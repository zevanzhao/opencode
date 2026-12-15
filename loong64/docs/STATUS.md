# Build status

Built on 2026-12-15 on a Loongson 3B6000:

- Debian forky/sid, kernel `7.3.6+deb14-loong64`, 24 CPUs
- `la64v1.0`, glibc
- bun 1.4.0 (la64v1.0), Zig 0.17.1 (OpenTUI), Zig 0.16.0 (Ghostty)
- cmake 4.4.5 (Rolldown/mimalloc), Rust 1.99.1

## Verification

| Check | Result |
| --- | --- |
| `opencode --version` | `opencode v2.5.1` |
| TUI under a pty | renders; service mode works |
| `opencode serve` | listens, stays up |
| Embedded Web UI (`GET /`) | `200`, 10152 bytes HTML; all `_assets` 200 |
| Web UI service worker | registration removed when `OPENCODE_NO_PWA=1` |
| File watcher | rebuilt `@parcel/watcher` binding; inotify `create` event received; no `watcher backend not supported` |
| Persistent PTY create + snapshot | `text: "EMBED> "`, cursor `{x:7,y:0}` |
| PTY colored output | text preserved (`hello\nred`); SGR styles are not in the checkpoint |

## Artifacts (SHA-256)

### 2.5.1 (TUI + PTY + Web UI + fixed watcher)

```
cdc9ed680feb64596399b1a43ef0d5edfc57c2563f551d2ea054d4482e37a6d4  opencode_2.5.1_loong64.deb                   (86 MB)
8b49a1513964491fb25ad7cb8010c6f4ad8bbab44cc725ca3a572b5730120351  opencode-linux-loong64-2.5.1.tar.gz          (122 MB)
fe94b8ccaec5e91ccb000a39f306db41f4cf1c4054915766987cef497279c206  opencode-linux-loong64-2.5.1.tar.xz          (86 MB)
968729690c8882cc139f9f10f678c35d13ca310421e7eecdeafc9c93fe87ca37  opencode-linux-loong64-2.5.1.tar.gz.part-aa  (90 MiB)
610165f6e3d1c9d2d9fdfb76e39b4a81efbe2a19a88b4d5cb80e7cb73bfafb99  opencode-linux-loong64-2.5.1.tar.gz.part-ab  (32 MB)
```

### 1.18.15 baseline

```
b02cac53a79474b0fc9ce13a0918ebbc5b659a80a52fd882d544e649b78ec9a8  opencode_1.18.15_loong64.deb
783205d4e8f521097e887d1380419fa8ea8210846d0bedab576018e814c03023  opencode-linux-loong64-1.18.15.tar.gz
```

## Remaining limitations

- No embedded ripgrep. The build uses `--skip-ripgrep`; the deb depends on the
  `ripgrep` package. Without `rg`, grep-based tools fail on loong64 because the
  `PLATFORM` table has no loong64 entry. Embedding the system `rg` 16.0.0 is the
  planned follow-up.
- PWA/service worker is disabled; the Web UI works online, offline/PWA caching
  is unavailable.
- iroh / machine-link is disabled.
- Terminal snapshots use a plain-text checkpoint, so SGR styles are not
  replayed after reattach; the visible text and cursor are preserved.
- Ghostty scrollback is capped at 10,000 lines (a 20,000-line test kept the last
  ~9,999); formatting a 2M-line scrollback exhausts memory.
- `format_rows` uses whole-screen `format(Plain)` instead of the crashing
  selection path; row/soft-wrap semantics may differ from upstream.
- OpenTUI is built with `-Dvideo=false` (no FFmpeg): image decoding via
  lcms/libwebp works, video/audio terminal features do not.
- Built with bun 1.4.0 while 2.5.1 asks for 1.4.4; the version check is relaxed
  with `OPENCODE_ALLOW_BUN_MISMATCH=1`.
- `bun-pty`'s x64 prebuilds are embedded but never loaded; opencode uses
  `opencode-pty`.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact and
  may fail or install an incompatible binary. Install from the deb/tar.
- Default TUI service startup can take several seconds and may log
  `Background service is unresponsive; recovery cannot preserve persistent
  terminals` if a previous service is not running; a new service is started.
- `models.dev` fetch can time out on slow networks (10s); the bundled models
  snapshot still works.