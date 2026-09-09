---
name: release-apk
description: >-
  契约兽 Android 正式版发版：升版本、更新公告、构建 APK、推送私有仓，
  并在公开仓 contract-beast-releases 创建 GitHub Release 上传安装包。
  在用户要求发版、发布版本、打正式包、上传 GitHub Release、同步发版文档时使用。
---

# 契约兽 · Android 发版 Skill

面向本仓库 `contract-beast`（私有源码）+ `Marimo-z/contract-beast-releases`（公开 APK / 官网）。

## 何时使用

- 用户说：发版、发布版本、打正式包、上传 Release、更新发版文档
- 需要把当前改动打成可下载的正式 APK 并出现在官网「下载 / 历史版本」

## 仓库约定

| 用途 | 仓库 |
|------|------|
| 源码 | `Marimo-z/contract-beast`（私有，remote 常为 `github`） |
| APK + Pages | `Marimo-z/contract-beast-releases`（公开） |

- 官网：https://beast.marimo.top/ （Pages，根目录须有 `CNAME` = `beast.marimo.top`）
- 下载：站点用 GitHub API 取最新 Release 的 `.apk`，**上传 Release 后官网会自动指向新包**
- APK 资源名建议：`contract-beast-x.y.z.apk`（与历史一致）；本地留存：`dist/契约兽-x.y.z.apk`（`dist/` gitignore）

## 版本号规则

语义化：`MAJOR.MINOR.PATCH+BUILD`

| 变更 | 升法 |
|------|------|
| 修复、文案、小优化 | PATCH + BUILD |
| 新功能、模块级改动 | MINOR + BUILD |
| 不兼容大改 | MAJOR + BUILD |

每次发包都必须递增 `BUILD`。

**必须同步的两处：**

1. `pubspec.yaml` → `version: x.y.z+build`
2. `lib/core/constants/app_constants.dart` → `appVersion` / `appBuild`

## 文档（发版时必改）

1. `lib/core/changelog/app_changelog.dart` — 列表**顶部**追加 `AppReleaseNote`（面向用户、口语化）
2. `README.md` →「更新公告」节**顶部**追加同版本条目（可含产物路径与 releases 链接）

日期用当天（用户环境时区）。

## 标准流程（按序执行）

### 1. 确认改动与分析

```powershell
$env:Path = "C:\Work\Tools\flutter\bin;" + $env:Path
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"
cd C:\Work\Project\contract-beast
flutter analyze
# 有相关单测时再跑：flutter test
```

### 2. 升版本 + 写公告

改 `pubspec.yaml`、`app_constants.dart`、`app_changelog.dart`、`README.md`。

### 3. 提交并推送私有仓

仅在用户要求提交/发版时 commit。PowerShell 示例：

```powershell
git add -A
# 勿提交 dist/、.env、密钥
$msg = @"
feat: x.y.z 简要说明

面向用户的一两句 why。
"@
git commit -m $msg
git push github HEAD
```

### 4. 构建正式 APK

```powershell
flutter build apk --release
New-Item -ItemType Directory -Force -Path dist | Out-Null
Copy-Item -Force `
  build\app\outputs\flutter-apk\app-release.apk `
  "dist\契约兽-x.y.z.apk"
Copy-Item -Force `
  "dist\契约兽-x.y.z.apk" `
  "dist\contract-beast-x.y.z.apk"
```

### 5. 公开仓创建 GitHub Release 并上传 APK

`gh` 未登录时可用 git credential 换 token，再调 API（与本项目既往做法一致）：

```powershell
$ver = "x.y.z"
$tag = "v$ver"
$apk = "dist\contract-beast-$ver.apk"
$notes = @"
## 契约兽 $ver

- 要点 1
- 要点 2
"@

$credOut = echo "protocol=https`nhost=github.com`n`n" | git credential fill 2>$null
$token = ($credOut | Select-String '^password=').ToString().Substring(9)
$headers = @{
  Authorization = "Bearer $token"
  Accept = 'application/vnd.github+json'
  'User-Agent' = 'contract-beast-release'
  'X-GitHub-Api-Version' = '2022-11-28'
}

# 创建 release（已存在则改用 GET 取 upload_url）
$body = @{
  tag_name = $tag
  name = "契约兽 $ver"
  body = $notes
  draft = $false
  prerelease = $false
} | ConvertTo-Json
$rel = Invoke-RestMethod -Method Post `
  -Uri 'https://api.github.com/repos/Marimo-z/contract-beast-releases/releases' `
  -Headers $headers -Body $body -ContentType 'application/json'

$uploadUrl = $rel.upload_url -replace '\{\?name,label\}', "?name=contract-beast-$ver.apk"
$bytes = [System.IO.File]::ReadAllBytes((Resolve-Path $apk))
Invoke-RestMethod -Method Post -Uri $uploadUrl -Headers $headers `
  -ContentType 'application/vnd.android.package-archive' -Body $bytes
```

若已安装并登录 `gh`：

```powershell
gh release create "v$ver" "dist/contract-beast-$ver.apk" `
  -R Marimo-z/contract-beast-releases `
  --title "契约兽 $ver" `
  --notes "$notes"
```

### 6. 宣传站（仅当改了 `site/`）

整目录同步到 `contract-beast-releases` 的 `main`（force 推静态站），**必须包含** `site/CNAME`（`beast.marimo.top`），否则 Pages 自定义域名会被清空。详见 `site/README.md`。

只发 APK、未改官网时：**跳过本步**。

### 7. 验收

- https://github.com/Marimo-z/contract-beast-releases/releases/latest 可见新 tag 与 APK  
- https://beast.marimo.top/ 下载指向新包（API 缓存可能延迟一两分钟）  
- App「我的 → 关于 / 更新说明」版本号为新版本  

## 检查清单

- [ ] `pubspec` 与 `app_constants` 版本一致  
- [ ] App 内 changelog + README 公告已追加  
- [ ] 私有仓已 push  
- [ ] `dist/契约兽-x.y.z.apk` 已生成  
- [ ] 公开仓 Release `vX.Y.Z` + `contract-beast-x.y.z.apk`  
- [ ] 未把密钥 / `dist` 提交进 git  
- [ ] 若部署站点：带上 `CNAME`  

## 注意

- 不要 `git push --force` 到 main（除非用户明确要求）  
- 不要跳过 hooks  
- Windows 无法打 iOS；iOS 见 `docs/IOS_GITHUB_ACTIONS.md`  
- Flutter SDK 本机路径常用：`C:\Work\Tools\flutter`
