# Build status

Built on 2026-12-14 on a Loongson 3B6000:

- Debian forky/sid, kernel `7.3.6+deb14-loong64`, 24 CPUs
- `la64v1.0` userspace, glibc
- bun 1.4.0 (la64v1.0, phorcys/bun-loong64)
- Zig 0.17.1 (OpenTUI) and 0.16.0 (Ghostty)

## Verification

| Check | 2.5.1 | 1.18.15 |
| --- | --- | --- |
| `opencode --version` | `opencode v2.5.1` | `1.18.15` |
| `opencode --help` | OK | OK |
| `opencode models` | OK | OK |
| `opencode serve --port ...` | listens, stays up | n/a |
| TUI under a pty (`script -qec`) | renders, stays up | n/a |
| `file` | ELF LoongArch, `libopentui.so`/`libfff_c.so` also LoongArch | same |

## Artifacts (SHA-256)

### 2.5.1

```
784c9425213a9383c708d1da7a122d735830a1608cd0a091bac815f7bf842ae4  opencode_2.5.1_loong64.deb
76724c98ecc10edae2fda13a43b8ca88105861ab62dbe3889895f0ac9adb79c3  opencode-linux-loong64-2.5.1.tar.gz
```

### 1.18.15

```
b02cac53a79474b0fc9ce13a0918ebbc5b659a80a52fd882d544e649b78ec9a8  opencode_1.18.15_loong64.deb
783205d4e8f521097e887d1380419fa8ea8210846d0bedab576018e814c03023  opencode-linux-loong64-1.18.15.tar.gz
```

## Degradations shipped in the 2.5.1 artifact

- Embedded web UI disabled (`--skip-web-ui`, missing loong64 `lightningcss`).
- iroh / machine-link disabled.
- No bundled ripgrep (install the `ripgrep` package).
- No persistent PTY / integrated terminal (the bash tool is unaffected).