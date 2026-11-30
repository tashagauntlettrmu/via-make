# Windows → GitHub Actions → TrollStore 全流程

本机路径（已备好 git 仓库）：

```
C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
```

---

## 第 1 步：在 GitHub 建空仓库

1. 打开 https://github.com/new
2. Repository name：`via-make`
3. 选 Private 或 Public 都行（Private 也能用 Actions，免费额度足够）
4. **不要勾** Add a README / .gitignore / license
5. Create repository → 记下地址，形如：

```
https://github.com/你的用户名/via-make.git
```

## 第 2 步：本机推送

PowerShell：

```powershell
cd C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
git remote add origin https://github.com/你的用户名/via-make.git
git push -u origin main
```

第一次推送会弹 GitHub 登录（浏览器授权），或者要求 Personal Access Token。

推送成功后，`main` 分支的 push 会自动触发 `.github/workflows/build-ipa.yml`。

## 第 3 步：取包

1. 打开仓库页面 → **Actions** 标签。
2. 应该有一条 `build-ipa` 正在跑（黄色），点进去。
3. 等 3–5 分钟变绿。
4. 页面底部 **Artifacts** → 下载 `ViaMake-unsigned-ipa`。
5. 解压得到 `ViaMake-unsigned.ipa`。

如果 Actions 列表是空的：说明 `.github/` 没推上去。回到第 2 步确认仓库根目录能看到 `.github/workflows/build-ipa.yml`（GitHub 网页上点 `Add file` 旁边的分支下拉，能看到 `.github` 文件夹）。

如果构建红了：点进失败的 job，找第一条 `error:`，对照 `docs/BUILD.md`，或直接贴给我。

## 第 4 步：传到手机

任选一条：

| 方式 | 操作 |
|---|---|
| 微信 | 文件传输助手发给自己 → 手机上保存到「文件」 |
| iCloud 云盘（Windows 版 iCloud） | 放进 iCloud Drive → 手机「文件」App → iCloud Drive |
| 局域网 | 手机用 Filza 开 WebDAV，电脑上传；或电脑开共享，手机「文件」→ 连接服务器 |
| 数据线 | iMazing / 3uTools 的文件管理，把 ipa 放进「文件」App 目录 |

### 如果 Actions 在启动前就被 cancelled / 仓库返回 403

现象：run 状态是 `cancelled` 且没有任何步骤；`git push` 或 API 返回

```
Your account is suspended. Please visit https://support.github.com
```

这是 GitHub 对新账号的自动风控，不是代码问题。三条路：

**A. 申诉（保留原仓库）**

1. 打开 https://support.github.com → Contact us → 说明这是个人开发项目。
2. 通常 1–3 个工作日恢复；恢复后 Actions 直接可用。

**B. 迁到 GitLab + Codemagic（不等申诉，推荐）**

详细步骤见 `docs/GITLAB_CODEMAGIC.md`，下面是速览。

```powershell
cd C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
git remote add gitlab https://gitlab.com/你的用户名/via-make.git
git push -u gitlab main
```

1. https://gitlab.com 注册 → New project → Create blank project → 名字 `via-make`（不要勾初始化）。
2. 跑上面的 `git push`（GitLab 用账号密码或 Access Token 都行）。
3. https://codemagic.io 注册（可用 GitLab 账号登录）→ Add application → 选 GitLab → 选 `via-make`。
4. 平台会自动读取仓库里的 `codemagic.yaml` → Start new build。
5. 构建完成 → Artifacts → 下载 `ViaMake-unsigned.ipa`。

免费额度每月 500 分钟 macOS，一次构建约 5–8 分钟。

**C. 借一台 Mac（最快）**

```bash
brew install xcodegen && cd ViaMake && xcodegen generate
open ViaMake.xcodeproj
```

选 Team → ⌘R 装到自己手机，或 Product → Archive → 导出 IPA。

记下它在「文件」App 里的位置（例如「我的 iPhone → 下载」）。

## 第 5 步：TrollStore 安装

前提：设备已装 TrollStore 2.x，系统在它支持范围内（Dopamine 的 15.0–16.6.1 arm64e 属于支持区间，具体以 TrollStore 官方支持表为准）。

1. 打开 TrollStore。
2. 右上角 `+` → **Install IPA File**。
3. 选「文件」里的 `ViaMake-unsigned.ipa`。
4. 进度走完，桌面出现 **ViaMake**。
5. 直接点开，不需要信任证书（TrollStore 用设备自身签名）。

如果点 IPA 没反应：先在「文件」里长按 → 共享 → 更多 → 用 TrollStore 打开。

## 第 6 步：第一次打开先验收

1. 界面应是 Via 风：顶部胶囊地址栏，底部五个图标。
2. 点底部 **滑块** → 改机中心，顶部有机型、系统、自洽度分数。
3. 点「换一台」，机型/屏幕/时区应变化。
4. 地址栏进 `browserleaks.com/canvas`，回改机中心点「自检」。
5. `platform / screen / dpr / timezone` 全绿 = 注入生效。

## 常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| Actions 没有 workflow | `.github` 没推上去 | `git ls-files .github` 确认；没有就 `git add .github && git commit && git push` |
| push 被拒 `non-fast-forward` | 建仓库时勾了 README | `git pull --rebase origin main` 再 push |
| 构建失败 `xcodegen: command not found` | workflow 被改过 | 用仓库内原版 workflow |
| 构建失败 `No such module 'WebKit'` | scheme 不对 | 确认 `project.yml` 未被改 |
| TrollStore 装完无图标 | 桌面缓存 | 注销或 `uicache -a` |
| 打开闪退 | 用了旧版带 App Group 的 entitlements | 用本仓库版本（entitlements 已清空） |
| 想改 Bundle ID | 与别人冲突 | 改 `project.yml` 里 `PRODUCT_BUNDLE_IDENTIFIER` 后重推 |

## 更新代码后怎么发新版

改完文件：

```powershell
cd C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
git add -A
git commit -m "update"
git push
```

Actions 自动重跑，重新下载 Artifact，TrollStore 覆盖安装即可（会保留配置）。
