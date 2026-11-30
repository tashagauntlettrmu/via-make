# 从「壳」到「自写内核」：分层与开口点

这不是一份"从零实现浏览器"的计划，是一份"哪些参数必须下探到引擎层、在哪开口"的地图。按层排，越往下成本越高。

## L0 官方 API（本项目已实现，零注入痕迹）

| 开口 | 能力 |
|---|---|
| `WKUserContentController` + `atDocumentStart` | JS 层全部参数（navigator/screen/Canvas/WebGL/Audio/时区/IDFA 注入） |
| `customUserAgent` | 请求头 UA 与 `navigator.userAgent` 一致 |
| `WKProcessPool` | 多标签共享进程池，降低内存 |
| `nonPersistent()` | 每次冷启动即全新会话 |

特点：Mach-O 干净，没有 `LC_LOAD_DYLIB` 注入，没有 dyld 镜像异常。代价是字体、原生 WebRTC、GPU 真值拿不到。

## L1 越狱注入（ElleKit / Substrate，3–7 天）

| 目标进程 | 能改 |
|---|---|
| 主 App | `UIDevice`、`UIScreen`、`NSLocale`、`NSTimeZone`、`CTCarrier`、`NSProcessInfo` |
| `com.apple.WebKit.WebContent` | `WebCore::FontCache` 字体枚举、`GraphicsContextGL` 的 GL 串、`WebGLRenderingContext::getParameter` |
| `com.apple.WebKit.Networking` | 请求头、Cookie 分区、DNS |

关键：`make.plist` 的 `Filter.Bundles` 就是这一层的开关。要做"浏览器专用"的注入，filter 只写自己的 bundle id，不碰别人的 App。

## L2 自写引擎（fork Chromium，3–6 个月）

| 层 | 开口 | 解决什么 |
|---|---|---|
| 渲染 / 光栅化 | Skia 的 `SkSurface::makeImageSnapshot`、`SkBitmapDevice` 舍入 | Canvas 像素与目标 GPU 一致，不是"加噪声"而是"换渲染" |
| 图形 | ANGLE 的 `GetStringi`、`RendererVendor` | WebGL 厂商/扩展/精度全对齐 |
| 字体 | FreeType/HarfBuzz + 自带字体子集 | 字体列表与度量可编程 |
| 文本/布局 | Blink `LayoutUnit` 的 1/64 舍入 | `getBoundingClientRect` 与 canvas 文本宽度自洽 |
| JS | V8 `Function.prototype.toString`、`Error.stack`、`Intl` ICU 数据版本 | 行为层指纹（检测器真正抓的东西） |
| 网络 | BoringSSL + uTLS 式 ClientHello、HTTP/2 SETTINGS | JA3/JA4、H2 帧序 |

必要条件：**JIT**。非越狱 iOS 拿不到，所以 L2 只在 Dopamine 这类环境成立。

## L3 内核（XNU patch，不建议）

| 目标 | 用途 |
|---|---|
| `MobileGestalt` 内核侧缓存 | 让系统级查询也返回伪造值 |
| `csr` / AMFI 状态 | 隐藏越狱（L6 那一层） |

风险：每版 iOS 重做，且影响整机稳定性。Secure Enclave / App Attest 仍然伪造不了。

## 参数 → 层 映射（决定你做到哪一层）

| 参数 | L0 | L1 | L2 |
|---|---|---|---|
| UA / navigator / screen | ✅ | — | ✅ |
| 时区 / 语言 | ✅ | ✅ | ✅ |
| Canvas 噪声 | ✅ | — | ✅（真渲染） |
| WebGL 串 | ✅ | ✅ | ✅ |
| 字体列表 | ❌ | ✅ | ✅ |
| WebRTC 本地 IP | ✅（阻断） | ✅（真禁用） | ✅ |
| JA3 / H2 | ❌ | ❌ | ✅ |
| GPU 扩展/精度 | ❌ | 部分 | ✅ |
| Serial / IDFA | ❌（web 不可见） | ✅（原生 App 可见） | ✅ |

## 落地顺序（如果真要走 L2）

1. 先在 L0 把参数模型、UI、注入层跑通（本项目已完成）。
2. 用 L1 补字体与 WebGL 真值，验证"参数是否自洽"（用 CreepJS 对照）。
3. 再决定要不要 fork Chromium。判断标准只有一条：**目标站点是否在 JA3/GPU 渲染层识别你**。如果只是 JS 层，L0+L1 足够，不需要 L2。
