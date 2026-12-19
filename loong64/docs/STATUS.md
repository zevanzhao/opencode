# Build status

Built on 2026-12-18/19 on a Loongson 3B6000:

- Debian forky/sid, kernel `7.3.6+deb14-loong64`, 24 CPUs
- `la64v1.0`, glibc
- bun 1.4.0 (la64v1.0), Zig 0.17.1 (OpenTUI 0.9.18), Zig 0.16.0 (Ghostty)
- Rust 1.99.1

## Verification

| Check | Result |
| --- | --- |
| `opencode --version` | `opencode v2.6.1` |
| TUI under a pty | renders; process stays up (OpenTUI 0.9.18) |
| `opencode serve` | listens, stays up |
| Embedded Web UI (`GET /`) | `200`, 14476 bytes HTML |
| Web UI assets | `boot.js` 200 (69403), `app.js` 200 (195658), `app_bg.wasm` 200 (27627040), `chunk-loader.js` 200 |
| File watcher | rebuilt `@parcel/watcher` binding; `create` event received; no `watcher backend not supported` |
| Persistent PTY create + snapshot | snapshot text `OC>`; running shell |
| Embedded ripgrep | rg 16.0.0 (`-pcre2`) hash `b23093e0...` present in the binary |
| `deb` after `dpkg-deb -x` | `opencode v2.6.1`; Depends `libc6 (>= 2.38), ca-certificates, libgcc-s1` |

## Artifacts (SHA-256)

```
28041823c9ef149ed99b98b2c3e0e5cefffa1942701f51274d933340c43e76cb  opencode_2.6.1_loong64.deb                   (84807064 bytes)
1f4ea696d3f3cef189c222105942d97af0934e7516b42dee6667fe6fb42770d5  opencode-linux-loong64-2.6.1.tar.gz          (123487371 bytes)
c176e5092edfdcfffa3afb449d23a793322d57c6eecbb87fbdad3608ed617ac7  opencode-linux-loong64-2.6.1.tar.xz          (84800048 bytes)
68ffa992e7562dfcf6ccffc1a174a2ebb0333f07487d941ea82b273c8f18573a  opencode-linux-loong64-2.6.1.tar.gz.part-aa  (94371840 bytes)
737a845954897045c70a1888eeafaf2abda80ff5c96cae788e732897f0ed398b  opencode-linux-loong64-2.6.1.tar.gz.part-ab  (29115531 bytes)
```

The deb depends on `libc6`, `ca-certificates` and `libgcc-s1` only (ripgrep is
embedded).

## Delta from 2.5.1

- OpenTUI 0.9.13 → **0.9.18**; the loong64 patch applies unchanged and the six
  widened FFI argument positions are unchanged.
- `process-daemon` 0.6.0 → **0.6.1**; Ghostty pin and formatter sources are
  unchanged, so the Zig/C shim port applies with only a `service.rs` context
  shift.
- Web UI: the Vite/Solid `packages/app` is gone. 2.6 embeds a Rune
  (Rust/wasm32) bundle. This port extracts the official x64 bundle from
  `@opencode/cli-linux-x64@2.6.1` (verified sha512) and embeds it, avoiding a
  wasm-bindgen/Binaryen/pwsh toolchain. No lightningcss, Rolldown, cmake or
  Node-based Vite build is needed.
- fff 0.10.5, `@parcel/watcher` 2.5.1 and ripgrep 16.0.0 are unchanged, so the
  existing loong64 native binaries are reused.
- bun requirement is still `1.4.4`; the build uses **1.4.0** with
  `OPENCODE_ALLOW_BUN_MISMATCH=1`.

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
