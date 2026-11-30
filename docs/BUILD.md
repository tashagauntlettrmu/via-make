# 编译与安装

两件事分开：**怎么编出包**、**怎么装进手机**。安装路线见 `docs/INSTALL.md`。

## 1. 有 Mac：直接编

```bash
brew install xcodegen
cd ViaMake
xcodegen generate
open ViaMake.xcodeproj
```

1. Target → Signing & Capabilities → 选 Team（免费 Apple ID 也行，7 天有效）。
2. 真机插上 → 选设备 → Run。
3. 首次运行提示「未受信任的开发者」：设置 → 通用 → VPN与设备管理 → 信任。

没有 xcodegen 时：Xcode → New Project → iOS App（SwiftUI，iOS 15）→ 删模板文件 → 把 `App/` 整个目录拖入 → Build Settings 填：

| 设置 | 值 |
|---|---|
| `INFOPLIST_FILE` | `App/Info.plist` |
| `CODE_SIGN_ENTITLEMENTS` | `App/ViaMake.entitlements` |
| `GENERATE_INFOPLIST_FILE` | `NO` |
| `TARGETED_DEVICE_FAMILY` | `1,2` |

## 2. 没 Mac：GitHub Actions 出包

`.github/workflows/build-ipa.yml` 已就绪，前提是仓库根目录就是 `project.yml` 所在层。

> runner 标签用 `macos-15`：`macos-14` 已被 GitHub 下线，用它会出现「任务启动前就被 cancelled、0 个步骤」。

1. 新建 GitHub 仓库，把 `ViaMake/` 里的**内容**推上去（不要把文件夹再套一层）。
2. Actions → `build-ipa` → Run workflow。
3. 3–5 分钟后在 Artifacts 取 `ViaMake-unsigned-ipa`，里面是 `ViaMake-unsigned.ipa`。

这个包未签名，直接装会闪退，必须按 `INSTALL.md` 签名后安装。

## 3. 预期告警（不是错误）

| 告警 | 处理 |
|---|---|
| `WKProcessPool` is deprecated | 忽略 |
| `javaScriptCanOpenWindowsAutomatically` deprecated | 忽略 |
| `onChange(of:perform:)` deprecated（iOS 17 SDK） | 忽略，为兼容 iOS 15 保留 |
| `nonisolated` on delegate methods | 忽略 |

## 4. 报错对照表

| 报错 | 原因 | 修法 |
|---|---|---|
| `cannot find 'InfoRow' in scope` | `MenuSheet.swift` 没进 target | 确认 `App/` 整个目录在 Compile Sources |
| `cannot find 'MachineCenter' in scope` | 新文件未加入 | 重新 `xcodegen generate` |
| `missing argument for parameter 'onMachine'` | RootView 与 MenuSheet 版本不一致 | 用工程内文件，别混旧副本 |
| `'foregroundStyle' is only available in iOS 15.0` | Deployment 低于 15 | target 设成 15.0 |
| `No such module 'WebKit'` | 在 macOS target 里编译 | 确认 platform 是 iOS |
| `Multiple commands produce Info.plist` | 同时开了 `GENERATE_INFOPLIST_FILE` | 设为 `NO` |
| `Signing requires a development team` | 未选 Team | 选 Team |
| Actions 报 `xcodegen: command not found` | 少了安装步骤 | 确认 `brew install xcodegen` 跑过 |
| `call to main actor-isolated initializer ... in a synchronous nonisolated context` | 某个类没标 `@MainActor` | 已修（`BrowserTab`）；若再出现，把报错行发我 |
| `main actor-isolated property cannot be referenced from a nonisolated context` | 同上 | 给对应类型加 `@MainActor` |

## 5. 首次运行验收

1. 启动后直接进入 Via 式界面：顶部胶囊地址栏、底部五项工具条。
2. 底部滑块图标进入改机中心，顶部显示机型、系统、自洽度分数。
3. 点「换一台」：机型 / 屏幕 / 时区 / Canvas 种子全变；已加锁的分组保持不变。
4. 打开 `https://browserleaks.com/canvas`，回改机中心点「自检」：`platform` / `screen` / `dpr` / `timezone` 应全绿。
5. 刷新页面 Canvas hash 不变；再点「换一台」hash 变化。
6. `navigator.userAgent` 应与配置里的 UA 完全一致。

## 6. 本期不包含

- 代理：`WKWebsiteDataStore.proxyConfigurations` 需要 iOS 17，Dopamine 15/16 用不了；NetworkExtension 分支未接。
- 引擎层：字体 / WebGL 真值仍是 JS 覆盖，见 `docs/ENGINE.md`。
