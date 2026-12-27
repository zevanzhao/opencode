# opencode 2.5.1 LoongArch64 构建与打包经验

> 适用于 2.5.1。2.6.1 的差异（OpenTUI 0.9.18、Rune Web UI、无 Vite/Rolldown、
> bun install 的 `@ibm/plex` 卡顿等）见
> [BUILD-EXPERIENCE-2.6.1.md](BUILD-EXPERIENCE-2.6.1.md)。

本文记录在 3B6000（Loongson 3B6000，Debian forky/sid，loongarch64，24 核）
上把 opencode 2.5.1 从源码构建、移植、验证、打包并发布到 GitHub 的完整经验。
目标是让后来者能复现，同时说明哪些路走不通、为什么。

## 1. 最终结果

- opencode 2.5.1 原生 loong64 二进制，包含：
  - TUI（OpenTUI 0.9.13，loong64 原生 `libopentui.so`）
  - 集成终端（`opencode-pty` / Ghostty VT）
  - 内嵌 Web UI（Vite 8 + Rolldown 1.2.5 + Tailwind 4.3.3）
  - 文件搜索（fff 0.10.5）
  - 文件监听（`@parcel/watcher` 2.5.1，自行重建的 N-API 绑定）
  - 内嵌 ripgrep 16.0.0（不启用 pcre2）
- 产物：`opencode_2.5.1_loong64.deb`（88 MB）、`opencode-linux-loong64-2.5.1.tar.gz`
  （124 MB）、`.tar.xz`（88 MB）。

## 2. 环境与版本矩阵

| 组件 | 版本/来源 | 说明 |
| --- | --- | --- |
| 系统 | Debian forky/sid，kernel 7.3.6+deb14-loong64，la64v1.0 | 3B6000，24 核，31 GB RAM |
| bun | 1.4.0（`phorcys/bun-loong64` 预编译） | opencode 2.5.1 写的是 1.4.4；版本检查放宽 |
| Zig | 0.17.1（OpenTUI）/ 0.16.0（Ghostty） | 两个版本都要，不能混用 |
| Rust | 1.99.1（系统） | ripgrep、lightningcss、Rolldown、PTY |
| cmake | 4.4.5（Debian 包解压） | Rolldown 的 mimalloc 需要 |
| OpenTUI | 0.9.13 + 我们的 loong64 补丁 | TUI 原生库 |
| fff | 0.10.5（源码） | 文件搜索原生库 |
| Ghostty VT | `ab0b9da9…`（process-daemon 固定） | PTY 的终端模拟 |
| lightningcss | 1.32.0 / 1.33.0（源码） | Tailwind 4.3.3 / Vite 8 |
| Rolldown | 1.2.5（源码） | Vite 8 的打包器 |
| ripgrep | 16.0.0（源码，`-pcre2`） | 内嵌搜索 |
| node | 24（从本机复制 + Debian externalized builtins 处理） | WebUI 构建需要 |

## 3. 目录与脚本

推荐布局：

```
$HOME/loong64-build/
├── src/                     # opencode、opentui、fff、ripgrep、lightningcss、rolldown
├── deps/2.5.1/              # libopentui.so、parcel-watcher.node、libfff_c.so、rg、opencode-pty
├── toolchain/               # bun、zig 0.17.1/0.16.0、cmake-root
└── out/2.5.1/               # deb、tar.gz、tar.xz、SHA256SUMS
```

脚本顺序：

```sh
./scripts/00-fetch.sh                 # 工具链、源码、补丁
./scripts/05-install-deps.sh          # bun install（需要 node + 头文件）
./scripts/12-build-parcel-watcher.sh  # 重建 @parcel/watcher（去掉 libnode 依赖）
./scripts/13-build-ripgrep.sh         # ripgrep 16.0.0，strip 后放入 deps
./scripts/10-build-opentui.sh         # libopentui.so
./scripts/20-build-fff.sh             # libfff_c.so
./scripts/30-build-pty.sh             # opencode-pty（Ghostty）
./scripts/18-setup-cmake.sh           # 只为 Rolldown/mimalloc 准备 cmake
./scripts/15-build-lightningcss.sh 1.32.0
./scripts/15-build-lightningcss.sh 1.33.0
./scripts/16-build-rolldown.sh
./scripts/17-install-web-native.sh    # rollup/esbuild/oxide-wasm
./scripts/40-build-opencode.sh        # 编译二进制（内嵌 WebUI/PTY/rg）
./scripts/50-package.sh               # deb + tar.gz + tar.xz + 拆分包
```

`OPENCODE_NO_PWA=1` 和 `OPENCODE_RIPGREP_PATH` 在 `40-build-opencode.sh` 中设置。

## 4. 关键问题与解决办法

### 4.1 bun 1.4.4 / WebKit：没有预编译，升级不可行

- opencode 2.5.1 的 `package.json` 写 `bun@1.4.4`，但 loong64 只有
  `phorcys/bun-loong64` 的 **1.4.0** 预编译。
- bun 1.4.4/1.4.5 固定 WebKit `d6375c72affe…`；loong64 的 WebKit 预编译只有
  1.4.0 时代的 `c9ad5813…`（以及更早的 `5488984…`、`b3ff33d…`），没有 `d637`。
- 用 `c9ad` 去编 1.4.4 会遇到 WebKit API 不匹配；从源码构建 `d637` WebKit
  又需要把 loong64 WebKit 补丁整体前移，工程量巨大。
- 结论：保留 bun 1.4.0，用 `OPENCODE_ALLOW_BUN_MISMATCH=1` 放宽版本检查。
  实测 TUI/PTY/WebUI 均正常；这是版本差异，不是已知运行时故障。
- 如果以后 phorcys 发布 `d637` WebKit loong64 预编译，再考虑升级 bun。

### 4.2 OpenTUI 0.9.13：Zig 与 translate-c

- 上游 OpenTUI 0.9.13 没有 loong64 目标。补丁：在 `packages/native/build.zig`
  的 `SUPPORTED_TARGETS` 增加
  `loongarch64-linux-gnu.2.36`，输出名 `loongarch64-linux`。
- Zig 0.17.1 的 glibc 头在 loong64 下报
  `bits/wordsize.h: #error unsupported ABI`，因为 translate-c 没有定义
  `__loongarch_grlen`。解决办法：在 miniaudio/yoga/opentui.h 的
  `addTranslateC` 上调用 `defineCMacro("__loongarch_grlen", "64")`。
- 原生库用 `zig build -Doptimize=ReleaseFast -Dvideo=false`。关闭视频
  （FFmpeg）避免额外依赖；图片（lcms/libwebp）仍然可用。
- opencode 侧通过构建插件把 `@opentui/core` 的 `chunk-bun-*.js` 里
  `resolveNativeLibraryPath` 在 loong64 下改为读取
  `path.dirname(process.execPath)/libopentui.so`；同时把
  `pointerSize` 的 loong64 也按 8 处理，并修正 `bun.toArrayBuffer` 在
  loong64 返回 `Error` 而不是抛异常的问题。

### 4.3 Ghostty / PTY：Zig 0.16、ABI shim、内存与崩溃

1. **Zig 版本**：Ghostty 明确要求 Zig 0.16.0；用 0.17.1 会报
   `no field named 'build_root'` / `required build version v0.16.0`。
2. **依赖下载**：Zig 0.16 在拉 Ghostty 的嵌套依赖时经常
   `HttpConnectionClosing`。解决办法是把 tarball/仓库预取到 Zig 全局缓存，
   或者用本地 HTTP 提供 tarball 后 `zig fetch`。关键点：`zig fetch <url>`
   要求当前目录是一个包（有 `build.zig`），所以要在某个包目录内执行；
   对没有 `build.zig` 的包，`zig fetch .` 会失败。
3. **`OPENCODE_ZIG_CPU=baseline`**：发布构建固定可移植 CPU；Ghostty 的
   build.rs 会把它传给 `-Dcpu`。3B6000 上建议加上。
4. **Rust 与 Zig 的结构体 ABI 不一致**：Ghostty 的
   `GhosttyFormatterTerminalOptions` 是大结构体按值传递；Rust 的
   `extern "C"` 与 Zig 编译的库在 loong64 上不一致，导致 formatter 崩溃/返回
   `Ghostty rejected an invalid value`。解决：加
   `packages/process-daemon/src/ghostty/shim.c`，函数接收指针再按值调用；
   `build.rs` 用同一套 Zig 编译 shim（`zig cc` + `zig ar`），Rust 调用 shim。
5. **scrollback 内存**：把 2,000,000 的 replay 容量直接当 Ghostty 的
   `max_scrollback`，`format(Plain)` 会尝试格式化 200 万行，导致崩溃/挂起。
   解决：`REPLAY_CAPACITY` 仍保留 2 MB，但 `GHOSTTY_SCROLLBACK = 10_000`。
   实测 20,000 行输出只保留最后约 9,999 行。
6. **VT formatter 仍不稳定**：即使加了 shim，`Format::Vt` 在 loong64 上仍会
   崩溃。解决：snapshot 的 checkpoint 改用纯文本（`Format::Plain` 的输出）。
   可见文本和光标保留，SGR 样式在重新 attach 时不会恢复。
7. **按行 selection 路径**：`format_row` 走 selection/grid-ref，在 loong64 上
   不稳定。解决：`format_rows` 改为整屏 `format(Plain)` 再切最后 N 行；
   空 buffer 的 `format_row`/`selection_text` 直接返回，不调用 Ghostty。

### 4.4 Parcel watcher：libnode.so.127

- phorcys 1.18.15 release 里的 `parcel-watcher.node` 是 Node 22 的 addon，
  `ldd` 依赖 `libnode.so.127`；干净 Debian loong64 没有这个库，服务日志会
  反复报 `watcher backend not supported`。
- 解决：在 `@parcel/watcher@2.5.1` 源码目录用 `node-gyp rebuild` 重建。
  需要 `npm_config_nodedir`（例如 `$HOME/node-dev`）和 node 24 头文件；
  产物不再依赖 `libnode`，Bun 可直接加载，实测收到 inotify `create` 事件。
- opencode 2.5.1 的 watcher 插件在 loong64 下生成的 require 改为
  `path.dirname(process.execPath)/parcel-watcher.node`，构建时把 sidecar
  复制到 `dist/.../bin`。

### 4.5 WebUI：lightningcss、Rolldown、PWA 和 node

- Vite 8 不再只用 Rollup，而是 **Rolldown**；CSS 用 **lightningcss**。
  两者都没有 linux-loong64 的 npm 预编译。
- lightningcss：
  - Tailwind 4.3.3 需要 `lightningcss@1.32.0`；Vite 8 还需要 1.33.0。
  - 分别从源码 `cargo build --release -p lightningcss_node`，把
    `liblightningcss_node.so` 重命名为
    `lightningcss.linux-loong64-gnu.node`，放到对应
    `node_modules/.bun/lightningcss@<ver>/node_modules/lightningcss/`。
  - 加载器先找 `lightningcss-linux-loong64-gnu` 包，再回退到包根目录的
    `../lightningcss.linux-loong64-gnu.node`。
- Rolldown：
  - `@rolldown/binding-wasm32-wasi` 在 loong64 Node 上因
    `Wasm SIMD unsupported` 不可用。
  - 从源码 `cargo build --release -p rolldown_binding`；mimalloc 需要 cmake，
    3B6000 没装 cmake，解压 Debian 的 cmake + `librhash1` + `libjsoncpp26`
    到用户目录，做一个设置 `CMAKE_ROOT`/`LD_LIBRARY_PATH` 的 wrapper。
  - 放置成 `@rolldown/binding-linux-loong64-gnu`（package.json + index.js），
    同时把 `.node` 放到 `rolldown/dist/shared/` 和 `rolldown/dist/`，
    覆盖加载器的两种回退。
- 其他原生包：`@rollup/rollup-linux-loong64-gnu@4.62.4`、
  对应版本的 `@esbuild/linux-loong64`、`@tailwindcss/oxide-wasm32-wasi@4.3.3`。
  Tailwind 的 oxide 在 loong64 走 WASI fallback。
- PWA：Workbox 在 Rolldown 写产物之前生成 precache，`dist` 还是空的，报
  `Couldn't find configuration for either precaching or runtime caching`。
  解决：`OPENCODE_NO_PWA=1` 时 `vite.pwa.ts` 返回空的 no-op 插件；
  同时 `entry.tsx` 的 `navigator.serviceWorker.register(...)` 用
  `VITE_OPENCODE_NO_PWA` 守卫，避免浏览器去注册不存在的 `sw.js`。
- node：vite 通过 `node` shebang 执行。Debian 的 node 把内置模块外部化到
  `/usr/share/nodejs`，如果只复制 node 二进制会报
  `Cannot load externalized builtin`。本机用 `unshare -rm` 把最小
  `/usr/share/nodejs`（undici、acorn、acorn-walk）bind mount 进去；
  在 3B6000 上用 `~/bin/ns-run` 包住构建。

### 4.6 ripgrep：没有官方 loong64 资产

- opencode 的 `PLATFORM` 表没有 loong64，`--skip-ripgrep` 会回退到系统 `rg`；
  没装 `rg` 时 grep 类工具会失败。
- 解决：源码构建 16.0.0（`cargo build --release`，不启用 pcre2），
  `strip -s` 后约 5 MB；给 `ripgrep.ts` 加 `OPENCODE_RIPGREP_PATH` 分支，
  构建时通过 `type: "file"` 嵌入；运行时优先系统 `rg`，否则用内嵌的。
- 不启用 pcre2 不是性能问题：ripgrep 默认用 Rust regex 引擎（有限自动机 +
  SIMD），通常比 PCRE2 快；PCRE2 只在 `-P/--pcre2` 或 lookaround/反向引用时
  使用。opencode 的适配器不使用 `-P`，所以没有影响；需要 PCRE2 时可加
  `--features pcre2` 并加 `libpcre2-8-0` 依赖。
- deb 不再依赖 `ripgrep`，改为 `libc6, ca-certificates, libgcc-s1`。

### 4.7 打包与 GitHub 限制

- deb 布局：二进制和 sidecar 放 `/usr/lib/opencode/`，`/usr/bin/opencode`
  是一个 exec wrapper，避免把 `.so`/`.node` 放到 `/usr/bin`。
- sidecar：`libopentui.so`、`parcel-watcher.node`、`libfff_c.so` 必须和
  可执行文件同目录；deb 放在 `/usr/lib/opencode`，tar 包放在顶层。
- GitHub 普通分支单文件限制 100 MiB：124 MB 的 tar.gz 拆成 90 MB + 34 MB
  `part-*`，同时提供 88 MB 的 `.tar.xz`；Release 资产可以直接放未拆分的
  tar.gz。
- 推送时仓库的 husky pre-push 会强制 bun 1.4.4 并跑全量检查；对 loong64
  分支用 `--no-verify` 跳过。

### 4.8 Bun 1.4.0 loong64 FFI：栈上的 32 位参数

- 症状：TUI 渲染 Markdown 时崩溃，`ot_markdown_read_leaf failed:
  InvalidArgument`（栈为 `setCode → leafText → markdownReadLeaf`）。任何
  paragraph/heading/code 的 leaf 读取都会失败。
- 定位：同一个 `libopentui.so`，用 Python ctypes（libffi）调用 13 参数的
  `ot_markdown_read_leaf` 返回 `OT_OK`；用 Bun FFI 调用返回 `-1`。仅把第 9、
  12 个参数从 `u32` 改成 `u64`，Bun 调用也返回 `OT_OK`。
- 根因：Bun 1.4.0 在 loongarch64 上，参数超过 8 个时，落在栈上的 32 位参数没有
  按 8 字节槽位对齐，导致其后的指针参数错位，native 端参数校验失败。寄存器里的
  `u32` 正常；只有“栈上且后面还有参数”的 `u32` 会触发。
- 规避：构建时在 `packages/cli/script/build.ts` 的 OpenTUI loong64 插件里，把
  受影响符号栈位置的 `u32` 声明改成 `u64`（C 端只读低 32 位，ABI 兼容）。
  受影响符号：`ot_markdown_read_leaf`（第 9、12 个）、
  `ot_edit_buffer_get_range`、`ot_text_buffer_replace_styled_batch`、
  `ot_embedded_terminal_encode_key`、`ot_session_input_feed`、
  `ot_buffer_draw_grayscale`（均为第 9 个）。
- 只改内嵌 JS 的参数声明，不需要重编 `libopentui.so`。重新跑
  `build-2.5.1-web.sh`（保留 WebUI 和内嵌 rg）再打包即可。
- 注意：带 `--skip-ripgrep` 的 CLI-only 构建会丢掉内嵌 rg；正式重建用完整脚本。

## 5. 验证清单

```sh
opencode --version                 # opencode v2.5.1
opencode models | head
timeout 5 script -qec './opencode --standalone' /dev/null   # TUI
timeout 5 ./opencode serve --port 5999                     # server
curl -s http://127.0.0.1:5999/ | head                      # embedded Web UI
strings opencode | grep <rg-sha256>                        # embedded ripgrep
strings opencode | grep -A2 'ot_markdown_read_leaf: {'     # FFI 栈参数已改 u64
```

TUI 里渲染一段含 fenced code block 的 Markdown，不应再出现
`ot_markdown_read_leaf failed: InvalidArgument`。

PTY/文件监听建议用 API 冒烟：

- 创建 session，`POST /api/experimental/session/:id/terminal` 启动 `/bin/sh -i`，
  再 `GET /api/experimental/persistent-pty/:ptyID/snapshot`，应看到 shell 提示符；
  纯文本 checkpoint 正常。
- 监听：直接 `createWrapper(require(parcel-watcher.node)).subscribe(...)`，
  写文件应收到 `create` 事件；服务日志不应出现 `watcher backend not supported`。
- Web UI：`GET /` 返回 200，`_assets` 里的 JS/CSS 都返回 200；不应再请求
  `sw.js`（PWA 注册已移除）。

## 6. 常见坑

- **网络**：3B6000 直连 GitHub 可能不通，代理隧道要重新建立；大文件走
  codeload 可能极慢，必要时用镜像或多个源。npm 大依赖建议本机代理安装后
  rsync `node_modules`。
- **bun install**：`@ff-labs/fff-bun` 的 `cpu` 只有 x64/arm64，bun 会跳过，
  需要手动安装；tree-sitter 的 node-gyp 需要 node 头文件，设置
  `npm_config_nodedir`。
- **Zig**：`zig fetch` 的 cwd 必须是包；嵌套依赖失败时先预取；OpenTUI 用
  0.17.1，Ghostty 用 0.16.0，别混。
- **ABI**：loong64 上 Rust 与 Zig 对大结构体按值传递不一致；不要试图用
  Rust 直接调 Ghostty 的 formatter options，走 C shim。
- **Bun loong64 FFI**：>8 参数时，栈上的 `u32` 参数不会按 8 字节槽位对齐；
  把该位置的 FFI 声明改成 `u64`（C 端只读低 32 位）。`ot_markdown_read_leaf`
  是最容易踩到的例子。
- **内存**：不要把 2 MB replay 容量直接当 Ghostty scrollback；10k 行足够。
- **node**：Debian 的 node externalized builtins；复制 node 时要处理
  `/usr/share/nodejs`，否则 node-gyp/vite 会失败。
- **GitHub**：Release 资产与分支存储独立；删除分支不会删除 Release 资产。
  分支单文件 100 MiB，Release 资产可更大。husky pre-push 用 `--no-verify`。
- **版本检查**：opencode 的 bun 版本检查是 `^1.4.4`；我们用 1.4.0 时必须设置
  `OPENCODE_ALLOW_BUN_MISMATCH=1`。

## 7. 已知限制（2.5.1）

- PWA/service worker 禁用；在线 Web UI 正常，离线/PWA 缓存没有。
- iroh / machine-link 禁用。
- PTY checkpoint 为纯文本，SGR 样式不恢复；scrollback 10,000 行。
- `format_rows` 用整屏格式化，软换行/行语义可能与上游略有差异。
- OpenTUI `-Dvideo=false`：没有 FFmpeg 视频/音频，图片可用。
- bun 1.4.0（1.4.4 需要 WebKit d637，当前没有 loong64 预编译）。
- 不要用 `opencode upgrade`；官方没有 loong64 资产，用 deb/tar 手动升级。

## 8. 后续可做的事

1. 等 phorcys 发布 WebKit `d6375c72` 的 loong64 预编译，再尝试 bun 1.4.4/1.4.5。
2. 用 `loong64/lightningcss` 的 loong64 预编译包替代源码构建，缩短重建时间。
3. 如果需要 PCRE2：`cargo build --release --features pcre2`，deb 加
   `libpcre2-8-0`，普通搜索速度不变。
4. 修 PWA：在 Rolldown 写完产物后再生成 Workbox precache，或改用自定义
   service worker；当前先禁用。
5. 尝试恢复 Ghostty 的 VT checkpoint（需要解决 loong64 formatter 崩溃）。
