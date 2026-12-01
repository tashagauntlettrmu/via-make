# ViaMake · iOS 指纹浏览器（Via 风 UI，Make 参数对齐）

一个自称"壳"但不装样子的浏览器：Via 式极简界面，参数模型照抄 `com.amg456.make 3.3.5`，Web 层在原包基础上补齐。

## 它做了什么

- **Via 式 UI**：顶部胶囊地址栏、底部四项工具条、标签页网格、菜单面板。
- **改机中心**（`⋯ → 改机中心`）：身份 / 硬件 / 网络 / 定位 / 语言时区 / Web / 注入 七组参数逐项展示，每项带 `Web / 原生 / 混合` 徽章；分组可加锁，"换一台"时锁定项保持不变；顶部是自洽度评分与冲突列表。
- **扫一扫**：地址栏右侧扫码图标，全屏取景、手电筒、自动识别二维码/条码，识别到网址直接打开，纯文本转搜索。
- **每次启动新指纹**：`nonPersistent` 存储，冷启动即丢弃 Cookie / localStorage / 缓存；随机指纹生成器从成套设备族里抽参数（机型↔屏幕↔核心↔UA 自洽）。
- **Make 参数对齐**：Serial / IOPlatformUUID / IDFV / IDFA / OpenUDID / 电量 / 磁盘 / 亮度 / 音量 / MAC / SSID / BSSID / RSSI / 运营商 MCC-MNC-ISO / 经纬度 / Locale / TimeZone / 机型表 / 版本表，全部进配置模型与编辑器。
- **Web 层**：Canvas 复刻 Make 的 `EP_DW_WEBF_191` 公式；WebGL 复刻 `Apple <hex(seed)>` / `ANGLE (Apple, …)`；另外补 navigator 全字段、时区（含夏令时）、屏幕、Audio、WebRTC 阻断、UA-CH、`[native code]` 伪装。
- **IDFA 注入**：复刻 Make 的 `HTTP.inject.idfa`，在 XHR / fetch / 表单 POST 里补 `idfa`、`advertising_id`、`advertisingIdentifier`。
- **Capacitor 垫片**：复刻它对 SplashScreen / StatusBar / AdMob 的放行，混合页面不卡启动。
- **反检测硬化（借鉴 OctoBrowser iOS）**：Symbol 私有注册表、`Error.stack` 清洗、描述符保真（`configurable:true`）、函数 `length/name` 对齐、配置读完即删、`matchMedia` + CSSOM 对齐伪造屏幕、Worker 传播、`window.webkit` 抹除。

## 构建

```bash
brew install xcodegen
cd ViaMake && xcodegen generate && open ViaMake.xcodeproj
```

Deployment target 15.0（Dopamine 覆盖 15.0–16.6.1）。真机跑；模拟器没有真实 WebGL/Canvas 差异。

编译报错对照表见 `docs/BUILD.md`，装到手机（含无 Mac 的 GitHub Actions + TrollStore 路线）见 `docs/INSTALL.md`。

不使用 XcodeGen 时：新建 iOS App（SwiftUI，iOS 15），把 `App/` 拖进去，按 `project.yml` 填 `INFOPLIST_FILE` 与 `CODE_SIGN_ENTITLEMENTS`。

## 对比与验证

```bash
node tests/payload.test.js     # 17 项断言：Make 公式逐像素、WebGL 串、IDFA 注入、时区 DST
python tests/check_project.py  # plist / yml / 括号 / 参数契约
```

真机对照页（内置菜单可直达）：

- `browserleaks.com/canvas`
- `abrahamjuliot.github.io/creepjs/`
- `api.ip.sb/ip`

## 边界

- 引擎是系统 WebKit。Make 的参数里有 90% 是原生身份（Serial/IDFA/运营商/电量），**网页读不到**，所以本项目把它们保留为配置项但不指望网站看见——这是诚实的对齐，不是假装全参数。
- 想让这些原生字段在 Web 层也生效，必须下探到 WebContent 注入或自写引擎，见 `docs/ENGINE.md`。
- 不做第三方 App 注入、不做授权/加密狗、不做 VPN：那是改机软件的职责。
- `nonPersistent` 意味着每次启动都要重新登录；要保留登录态就把某个配置固定下来（`pinned`）。

## 文件地图

```
App/
  ViaMakeApp.swift
  Models/     MakeProfile（参数模型）· ProfileGenerator（成套随机）· DeviceCatalog · ProfileStore · Coherence（自洽校验 + 分组锁合并）
  Engine/     payload.js（注入层）· WebPayload（配置 + 载荷）· Probe（探针 + SelfCheck 比对）
  Web/        BrowserController（WKWebView）· TabStore（多标签）
  Views/      RootView（Via 式壳）· MachineCenter（改机中心）· TabGrid · MenuSheet · ProfileEditor · DiagnosticsView
docs/         MAKE_PARITY.md（参数解剖）· ENGINE.md（分层开口点）· BUILD.md（编译跑通清单）
tests/        payload.test.js · check_project.py
```
