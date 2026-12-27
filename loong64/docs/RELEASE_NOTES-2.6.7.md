# opencode 2.6.7 LoongArch64 (loong64)

## 中文版

本版本是 OpenCode 2.6.7 的龙架构（LoongArch64 / loong64）原生构建，在龙芯 3B6000 上完成编译与验证（Debian forky/sid，la64v1.0，glibc）。相比之前的 2.6.1 构建，本次升级到上游最新稳定版本 v2.6.7。

### 包含内容

- TUI：基于 OpenTUI 0.9.18 源码构建，包含 loong64 的 Zig/Bun FFI 修复
- 集成终端：基于 opencode-pty 0.6.1（Ghostty VT）源码构建
- Web UI：内嵌官方 2.6.7 Rune（Rust/wasm32）资源包；wasm/js/html 与处理器架构无关，提取自经过校验的 `@opencode/cli-linux-x64@2.6.7` npm 包
- 文件搜索：fff 0.10.5 原生库
- 文件监听：重新编译的 `@parcel/watcher` 2.5.1 绑定（不依赖 libnode）
- 内嵌 ripgrep 16.0.0（未启用 pcre2）

### 产物

- `opencode_2.6.7_loong64.deb`
- `opencode-linux-loong64-2.6.7.tar.gz`（分支中拆分为 `.part-aa` / `.part-ab`，Release 可直接上传未拆分文件）
- `opencode-linux-loong64-2.6.7.tar.xz`
- `SHA256SUMS`

### SHA-256

```text
0973dfdabac4c584f54efc343b6fc7bf3a3b826b48df664780994c4b2c7fdbc6  opencode_2.6.7_loong64.deb
d4fca37d5f7000110a8b783436a755aacd51fe0ed9f1ae1501f70f194cf5c038  opencode-linux-loong64-2.6.7.tar.gz
9a95ab539f21cc2ad104e2df0783d96cf38958c13b7f523958bfe2f6b7cfda73  opencode-linux-loong64-2.6.7.tar.xz
```

### 安装

Debian 系安装：

```sh
sudo dpkg -i opencode_2.6.7_loong64.deb
```

或者使用独立压缩包：

```sh
tar -xzf opencode-linux-loong64-2.6.7.tar.gz
# 或：tar -xJf opencode-linux-loong64-2.6.7.tar.xz
./opencode --version
```

独立压缩包需要将 `opencode`、`libopentui.so`、`parcel-watcher.node`、`libfff_c.so` 四个文件放在同一目录。deb 仅依赖 `libc6 (>= 2.38)`、`ca-certificates` 和 `libgcc-s1`。

### 上游 2.6.1 → 2.6.7 主要变化

- 2.6.3 / 2.6.4：Web UI 鉴权和崩溃修复、支持更多浏览器、恢复 Desktop 会话与侧栏功能、扩展 GUI 插件 SDK
- 2.6.5：可配置提示词快捷键、项目侧栏操作、文件预览改进、Gemini Helium 默认模型
- 2.6.6：Web 和远程服务器上的 GUI 插件、改进侧栏标题、媒体面板无限滚动
- 2.6.7：更多模型支持 Persistent 模式、会话可导出为 Markdown/JSON、内联 HTML 预览、屏幕阅读器模式、`decision()` 支持 Azure OpenAI 和 Google Vertex AI，以及其他核心修复

### 龙架构状态与注意事项

- 上游原生依赖版本与 2.6.1 一致：OpenTUI 0.9.18、opencode-pty 0.6.1、Ghostty `ab0b9da9…`、fff 0.10.5、`@parcel/watcher` 2.5.1、ripgrep 16.0.0。现有 loong64 补丁可无修改地应用到 v2.6.7。
- 构建使用 bun 1.4.0（2.6.7 要求 1.4.4，已放宽版本检查）；bun 1.4.4 所需的 WebKit 版本目前没有 loong64 预编译包。
- iroh / machine-link 在 loong64 上禁用（没有对应绑定）。
- PTY 快照使用纯文本 checkpoint，重新连接后不重放 SGR 样式，但保留可见文本和光标位置；scrollback 上限为 10,000 行。
- OpenTUI 构建时关闭了 FFmpeg（`-Dvideo=false`），因此不提供终端视频/音频功能。
- 不要使用 `opencode upgrade`，官方更新器没有 loong64 产物。

### 已验证

- 解包后的 deb 程序和独立 tar 包运行 `opencode --version` 均为 `opencode v2.6.7`
- TUI 在 pty 下正常渲染并保持运行（`OpenCode ... 2.6.7`）
- `opencode serve` 正常监听并提供 Web UI
- Web UI 资源均可访问：`GET /` 返回 200（12569 字节），`boot.js` 200（59213），`chunk-loader.js` 200（24130），`app.js` 200（148642），`app_bg.wasm` 200（29444128）
- 持久化 PTY 创建与快照正常，快照文本为 `OC> `，光标位置 `(4, 0)`
- 文件监听正常：`fs.watch` 返回 204，日志显示使用 inotify/node 后端
- 文件搜索正常：`fs.find` 能找到测试文件 `hello.txt`
- 二进制中包含内嵌 ripgrep 16.0.0 的 SHA-256 标识

### 源码与构建文档

<https://github.com/zevanzhao/opencode/tree/loong64-2.6.7/loong64>

## English Version

This is a native LoongArch64 (loong64) build of OpenCode 2.6.7, compiled and verified on a Loongson 3B6000 running Debian forky/sid (la64v1.0, glibc). It upgrades the previous 2.6.1 LoongArch64 build to the latest stable upstream release, v2.6.7.

### Included

- TUI: built from OpenTUI 0.9.18 source with the loong64 Zig/Bun FFI fixes
- Integrated terminal: built from opencode-pty 0.6.1 (Ghostty VT) source
- Web UI: embeds the official 2.6.7 Rune (Rust/wasm32) bundle; its wasm/js/html payload is architecture-independent and was extracted from the verified `@opencode/cli-linux-x64@2.6.7` npm package
- File search: fff 0.10.5 native library
- File watching: rebuilt `@parcel/watcher` 2.5.1 binding with no libnode dependency
- Embedded ripgrep 16.0.0 built without pcre2

### Artifacts

- `opencode_2.6.7_loong64.deb`
- `opencode-linux-loong64-2.6.7.tar.gz` (split into `.part-aa` / `.part-ab` in the branch; the Release can carry the unsplit file)
- `opencode-linux-loong64-2.6.7.tar.xz`
- `SHA256SUMS`

### SHA-256

```text
0973dfdabac4c584f54efc343b6fc7bf3a3b826b48df664780994c4b2c7fdbc6  opencode_2.6.7_loong64.deb
d4fca37d5f7000110a8b783436a755aacd51fe0ed9f1ae1501f70f194cf5c038  opencode-linux-loong64-2.6.7.tar.gz
9a95ab539f21cc2ad104e2df0783d96cf38958c13b7f523958bfe2f6b7cfda73  opencode-linux-loong64-2.6.7.tar.xz
```

### Install

Debian package:

```sh
sudo dpkg -i opencode_2.6.7_loong64.deb
```

Or use the standalone archive:

```sh
tar -xzf opencode-linux-loong64-2.6.7.tar.gz
# or: tar -xJf opencode-linux-loong64-2.6.7.tar.xz
./opencode --version
```

The standalone archive expects `opencode`, `libopentui.so`, `parcel-watcher.node` and `libfff_c.so` in the same directory. The deb depends only on `libc6 (>= 2.38)`, `ca-certificates` and `libgcc-s1`.

### Upstream changes since 2.6.1

- 2.6.3 / 2.6.4: Web UI auth and crash fixes, broader browser support, restored Desktop session/sidebar features, GUI plugin SDK expansions
- 2.6.5: configurable prompt shortcuts, project sidebar actions, file preview improvements, Gemini Helium default
- 2.6.6: GUI plugins on Web and remote servers, refined sidebar headers, media panel infinite scroll
- 2.6.7: Persistent mode on more models, session export as Markdown/JSON, inline HTML previews, screen-reader mode, Azure OpenAI and Google Vertex AI support in `decision()`, plus other core fixes

### LoongArch64 status and limitations

- Upstream native dependencies are unchanged from 2.6.1: OpenTUI 0.9.18, opencode-pty 0.6.1, Ghostty `ab0b9da9…`, fff 0.10.5, `@parcel/watcher` 2.5.1 and ripgrep 16.0.0. The existing loong64 patches apply cleanly to v2.6.7 without changes.
- Built with bun 1.4.0 while 2.6.7 asks for 1.4.4 (the version check is relaxed); bun 1.4.4 needs a WebKit revision with no loong64 prebuilt.
- iroh / machine-link is disabled on loong64 because no binding is available.
- PTY snapshots use a plain-text checkpoint, so SGR styles are not replayed after reattach; visible text and cursor position are preserved. Scrollback is capped at 10,000 lines.
- OpenTUI is built with FFmpeg disabled (`-Dvideo=false`), so video/audio terminal features are unavailable.
- Do not use `opencode upgrade`: the official updater has no loong64 artifact.

### Verified

- `opencode --version` reports `opencode v2.6.7` for both the unpacked deb payload and the standalone tar archive
- TUI renders under a pty and stays alive (`OpenCode ... 2.6.7`)
- `opencode serve` listens and serves the Web UI
- Web UI assets respond correctly: `GET /` 200 (12569 bytes), `boot.js` 200 (59213), `chunk-loader.js` 200 (24130), `app.js` 200 (148642), `app_bg.wasm` 200 (29444128)
- Persistent PTY create and snapshot work; snapshot text is `OC> ` at cursor `(4, 0)`
- File watching works: `fs.watch` returns 204 and logs show the inotify/node backend
- File search works: `fs.find` finds `hello.txt`
- The embedded ripgrep 16.0.0 SHA-256 marker is present in the binary

### Source and build docs

<https://github.com/zevanzhao/opencode/tree/loong64-2.6.7/loong64>
