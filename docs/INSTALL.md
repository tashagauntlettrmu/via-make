# 装到手机上（Dopamine · iOS 15–16.6.1）

本项目是源码工程，必须先「编译出 .ipa」，再「签名并安装」。按你手上有没有 Mac 选路线。

| 路线 | 需要 | 有效期 | 适合 |
|---|---|---|---|
| A | Mac + 免费 Apple ID | 7 天，到期重签 | 想立刻在手机上跑 |
| B | Windows + GitHub + TrollStore | 永久（设备签名） | Dopamine 用户首选 |
| C | Windows + Sideloadly + 免费 Apple ID | 7 天，插线重签 | 不想装 TrollStore |
| D | 付费开发者账号 + 任意签名工具 | 1 年 | 长期自用 |

## 路线 A：有 Mac

```bash
brew install xcodegen
cd ViaMake && xcodegen generate && open ViaMake.xcodeproj
```

1. 选 Team（免费账号即可），Bundle ID 保持 `com.viamake.browser` 或改成你自己的唯一值。
2. iPhone 插线 → 顶部选设备 → ⌘R。
3. 手机上：设置 → 通用 → VPN与设备管理 → 开发者 App → 信任。
4. 免费证书 7 天到期，重跑一次即可。

## 路线 B：Windows + TrollStore（推荐，永久）

### B1. 出包

1. GitHub 新建仓库（Private 也行）。
2. 把 `ViaMake/` **里面的内容**推到仓库根目录 —— `project.yml`、`App/`、`.github/` 要在最外层。
3. 仓库 → Actions → `build-ipa` → Run workflow。
4. 等 3–5 分钟 → 下载 Artifact `ViaMake-unsigned-ipa` → 解压得到 `ViaMake-unsigned.ipa`。

### B2. 装机

1. 确认 TrollStore 已安装且为 2.x（支持表以官方为准；Dopamine 的 15.0–16.6.1 arm64e 在支持范围）。
2. 把 IPA 传到手机（AirDrop / 文件 App / 局域网）。
3. 文件 App 里点 IPA → 用 TrollStore 打开；或 TrollStore → 右上 `+` → 选 IPA。
4. 安装完成后桌面出现 **ViaMake**，直接打开。

TrollStore 用设备自身的 CoreTrust 签名，不需要 Apple ID，不会 7 天掉签。

> 如果 TrollStore 不认这个包：用 Filza 解压 IPA，把 `Payload/ViaMake.app` 放进 `/var/jb/Applications/`（或 `/Applications/`），然后在终端 `ldid -S ViaMake.app/ViaMake`，重启桌面（`killall SpringBoard`）。这条是越狱手装，Dopamine 的 rootless 路径是 `/var/jb`。

## 路线 C：Windows + Sideloadly（不装 TrollStore）

1. 电脑装 iTunes（或 Apple Devices）与 Sideloadly。
2. 按 B1 拿到 IPA。
3. iPhone 插线 → Sideloadly 拖入 IPA → 填 Apple ID → Start。
4. 手机上信任证书（同路线 A 第 3 步）。
5. 7 天到期需重新签一次；不想重签就走路线 B/D。

## 路线 D：付费账号

有 $99 开发者账号时，任意签名工具（Sideloadly / ESign / Feather）都能签一年，不需要每周重签。

## 装不上时按这个顺序查

| 现象 | 原因 | 处理 |
|---|---|---|
| 安装时提示 `Unable to Install` / 图标灰 | 包未签名或签名失效 | 走 TrollStore / 重新用 Sideloadly 签 |
| 打开秒退 | 签名 entitlement 不匹配（例如带了未授权的 App Group） | 本项目 entitlements 已清空；若你自行加过 App Group，删掉再重签 |
| 提示「App 需要更新」 | 设备系统低于 15.0 | 本项目 deployment 是 15.0，Dopamine 区间内没问题 |
| Xcode 报 Team 缺失 | 没登录 Apple ID | Xcode → Settings → Accounts 登录 |
| Actions 产物没有 .ipa | 构建失败 | 看 Actions 日志里 `xcodebuild` 的第一条 error，对照 BUILD.md |
| TrollStore 装完没图标 | 桌面缓存 | 注销/重启桌面，或 `uicache -a` |

## 装好之后先做这三件事

1. 打开改机中心，确认顶部机型与自洽度正常显示。
2. 点「换一台」，再进 `browserleaks.com/canvas` 对照 hash 是否变化。
3. 点「自检」，看 `platform / screen / dpr / timezone` 是否全绿——不全绿说明注入没进页面，把报告截图给我。
