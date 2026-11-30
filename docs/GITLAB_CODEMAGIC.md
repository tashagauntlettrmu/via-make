# GitLab + Codemagic 出包（不需要 GitHub）

目标：不依赖被冻结的 GitHub 账号，拿到 `ViaMake-unsigned.ipa`。

## 1. GitLab 建空项目（网页，1 分钟）

1. https://gitlab.com/users/sign_up 注册（邮箱验证）。
2. https://gitlab.com/projects/new#blank_project
3. Project name：`via-make`
4. **不要勾** Initialize repository with a README
5. Visibility 选 Private 或 Public
6. Create project → 复制地址：

```
https://gitlab.com/你的用户名/via-make.git
```

## 2. 推代码（本机）

### 方式 A：账号密码 / Access Token

```powershell
cd C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
git remote add gitlab https://gitlab.com/你的用户名/via-make.git
git push -u gitlab main
```

第一次会问：

```
Username: 你的 GitLab 用户名
Password: 账号密码，或 Access Token
```

建议用 Token（GitLab 对 2FA 账号只收 Token）：

1. https://gitlab.com/-/user_settings/personal_access_tokens
2. Add new token → 名字 `via-make` → 勾 **`write_repository`** → 过期日随意
3. 生成后复制，粘到 Password 位置

### 方式 B：一条命令带 Token（不用交互）

```powershell
git push "https://oauth2:你的TOKEN@gitlab.com/你的用户名/via-make.git" main
```

## 3. Codemagic 构建

1. https://codemagic.io/signup → **Sign up with GitLab**（不要用 GitHub）。
2. 授权后 → **Add application** → 选 **GitLab** → 选 `via-make` → **Check for configuration files**。
3. Project type 选 **iOS App**（不是 Flutter）。
4. 仓库里已有 `codemagic.yaml`，平台会自动读取 → 右上 **Start new build**。
   - 若界面要求选 scheme，直接选 `ViaMake`；没有就跳过，yaml 里用的是 `xcodegen generate` 后动态生成的工程。
5. 构建 5–8 分钟。日志里会看到：
   - `Generate project`
   - `Build unsigned app`（xcodebuild）
   - `artifact ready: .../ViaMake-unsigned.ipa`
6. 完成后该次构建页面 **Artifacts** → 下载 `ViaMake-unsigned.ipa`。

免费额度：每月 500 分钟 macOS。一次约 6 分钟，够跑 80 次。

## 4. 装到手机

1. 把 ipa 传到手机（微信文件传输助手 / iCloud 云盘 / Filza WebDAV）。
2. TrollStore → 右上 `+` → **Install IPA File** → 选 ipa。
3. 桌面出现 ViaMake，直接打开。

## 5. 之后改代码怎么发新版

```powershell
cd C:\Users\Administrator\Documents\Codex\2026-11-30\ios\outputs\ViaMake
git add -A
git commit -m "update"
git push gitlab main
```

Codemagic 可开 **自动构建**（App 设置 → Build triggers → 勾 Push），推完自动出包。

## 常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| push 提示 `Authentication failed` | 用了账号密码但有 2FA | 改用 Access Token（`write_repository`） |
| Codemagic 找不到 `codemagic.yaml` | 分支不是 main 或文件没推上去 | 仓库页确认根目录有 `codemagic.yaml` |
| 构建报 `xcodegen: command not found` | 用了旧 yaml | 用仓库内版本（第一步就是 `brew install xcodegen`） |
| 构建报 `No such module 'WebKit'` | 选成了 Flutter/macOS 项目类型 | 重新 Add application，选 iOS App |
| 产物是 zip 不是 ipa | Artifacts 打包方式 | 下载后解压，里面就是 `ViaMake-unsigned.ipa` |
| 装完打不开 | 用了旧版 entitlements | 用本仓库版本，entitlements 已清空 |
