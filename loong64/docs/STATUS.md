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
| File watcher | rebuilt `@parcel/watcher` binding; inotify events; no `watcher backend not supported` |
| Persistent PTY create + snapshot | `text: "RG> "`, running shell |
| Embedded ripgrep | rg 16.0.0 (`-pcre2`) hash `b23093e0...` present in the binary; no system rg needed |
| PTY colored output | text preserved; SGR styles are not in the checkpoint |

## Artifacts (SHA-256)

### 2.5.1 final (TUI + PTY + Web UI + watcher + embedded rg)

```
7266b05b702b9f2e2051d77458231bc803d3449867a7c21d9daef5916cdeacc9  opencode_2.5.1_loong64.deb                   (88 MB)
7bc9b9015ece3fb7fbc9a1bbd2f9d7f3ccd1180d322cb188990841e2262dd873  opencode-linux-loong64-2.5.1.tar.gz          (124 MB)
7996fae808454bc9acf11dd4360ce410ed43850037e663684992b0b415f258be  opencode-linux-loong64-2.5.1.tar.xz          (88 MB)
d547eede7e922d98466e61d717b0e9171867074c2a4e922f56cc169449bc63de  opencode-linux-loong64-2.5.1.tar.gz.part-aa  (90 MiB)
cc11bdb06eba61666d54b607cc1c8df319a473d35e9633d1adc847054a457d96  opencode-linux-loong64-2.5.1.tar.gz.part-ab  (34 MB)
```

The deb no longer depends on `ripgrep`; it depends on `libc6`, `ca-certificates`
and `libgcc-s1`.

### 1.18.15 baseline

```
b02cac53a79474b0fc9ce13a0918ebbc5b659a80a52fd882d544e649b78ec9a8  opencode_1.18.15_loong64.deb
783205d4e8f521097e887d1380419fa8ea8210846d0bedab576018e814c03023  opencode-linux-loong64-1.18.15.tar.gz
```

## bun 1.4.4 / 1.4.5 experiment

The loong64 organization has no bun; `phorcys/bun-loong64` latest is 1.4.0.
bun 1.4.4/1.4.5 pin WebKit `d6375c72…`, while the only loong64 WebKit
prebuilts are `c9ad5813…`/`5488984…`/`b3ff33d…` (1.4.0 era) and there is no
`d637` branch. Building 1.4.4 would first require a loong64 WebKit `d637` build
(or an incompatible `c9ad` build). The 2-hour experiment was stopped and the
build remains on **bun 1.4.0**, which is fully verified. This is a version-check
difference only (`OPENCODE_ALLOW_BUN_MISMATCH=1`), not a known runtime failure.

## Remaining limitations

- PWA/service worker is disabled; the Web UI works online, offline/PWA caching
  is unavailable.
- iroh / machine-link is disabled.
- Terminal snapshots use a plain-text checkpoint, so SGR styles are not
  replayed after reattach; visible text and cursor are preserved.
- Ghostty scrollback is capped at 10,000 lines; a 20,000-line test kept the last
  ~9,999.
- `format_rows` uses whole-screen `format(Plain)` instead of the crashing
  selection path; row/soft-wrap semantics may differ from upstream.
- OpenTUI is built with `-Dvideo=false` (no FFmpeg): image decoding works,
  video/audio terminal features do not.
- Built with bun 1.4.0 while 2.5.1 asks for 1.4.4; the version check is relaxed.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.
- Default TUI service startup can take several seconds and may log a recovery
  warning if no previous service is running.
- `models.dev` fetch can time out on slow networks; the bundled snapshot works.