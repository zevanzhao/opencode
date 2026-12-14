# Build status

Built on 2026-12-15 on a Loongson 3B6000:

- Debian forky/sid, kernel `7.3.6+deb14-loong64`, 24 CPUs
- `la64v1.0`, glibc
- bun 1.4.0 (la64v1.0, phorcys/bun-loong64)
- Zig 0.17.1 (OpenTUI), Zig 0.16.0 (Ghostty)
- cmake 4.4.5 (Rolldown/mimalloc), Rust 1.99.1

## Verification

| Check | Result |
| --- | --- |
| `opencode --version` | `opencode v2.5.1` |
| `opencode models` | OK |
| TUI under a pty (`script -qec`) | renders, stays up |
| `opencode serve` | listens, stays up |
| Embedded Web UI (`GET /`) | `200`, 10152 bytes HTML |
| Persistent PTY create + snapshot | `text: "EMBED> "`, cursor `{x:7,y:0}` |
| `file` | ELF LoongArch; OpenTUI/fff sidecars also LoongArch |

## Artifacts (SHA-256)

### 2.5.1 (TUI + PTY + Web UI)

```
43278c0c167a02c98c3a3c14d9dfe576fbf205d06d9a8336a126bc7b0d11d821  opencode_2.5.1_loong64.deb                   (86 MB)
e89a216dc290a5315bd0a8632bdd23b8086263c1899fcb9107a8e9b27e20f9f6  opencode-linux-loong64-2.5.1.tar.gz          (122 MB)
512f92522f997c65633f6353bd5802f18641f457e0f7140c016da4457cbbe474  opencode-linux-loong64-2.5.1.tar.xz          (86 MB)
314c016ae36afbe60de9a2a35e56ddb6cbfe9e0ee308115829b7a2aaa6973526  opencode-linux-loong64-2.5.1.tar.gz.part-aa  (90 MiB)
7e1765b6ccbdd6963674babd6b8dcfbf82eab2e70c76a9b6db7f953a3addc4b0  opencode-linux-loong64-2.5.1.tar.gz.part-ab  (32 MB)
```

Reassemble the split archive:

```sh
cat opencode-linux-loong64-2.5.1.tar.gz.part-?? > opencode-linux-loong64-2.5.1.tar.gz
sha256sum -c <<< "e89a216d...  opencode-linux-loong64-2.5.1.tar.gz"
```

GitHub's per-file limit is 100 MiB on branches, hence the split parts and the
`.tar.xz`. A Release can carry the unsplit `.tar.gz`.

### 1.18.15 baseline

```
b02cac53a79474b0fc9ce13a0918ebbc5b659a80a52fd882d544e649b78ec9a8  opencode_1.18.15_loong64.deb
783205d4e8f521097e887d1380419fa8ea8210846d0bedab576018e814c03023  opencode-linux-loong64-1.18.15.tar.gz
```

## Degradations in 2.5.1

- PWA/service worker disabled (`OPENCODE_NO_PWA=1`); Web UI works online.
- iroh / machine-link disabled.
- No bundled ripgrep (install the `ripgrep` package).
- Terminal snapshots use a plain-text checkpoint (Ghostty's loong64 VT formatter
  is unstable); visible text and cursor are preserved, SGR styles are not.
- Ghostty scrollback capped at 10,000 lines; 2 M-line formatting exhausts memory.