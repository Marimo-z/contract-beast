# iOS · GitHub Actions 打包说明

私有仓用 **GitHub Actions（macOS）** 打 IPA，产物可在 Actions Artifact 下载，也可挂到本仓 Release。

> Apple 规定：必须在 macOS + 签名证书下才能打出可安装 IPA。本机是 Windows 时，只能走这条云构建。

## 前置条件

1. [Apple Developer](https://developer.apple.com) 账号（个人约 ¥688/年）
2. 在开发者后台注册 App ID：`com.contractbeast.contractBeast`
3. 创建证书与描述文件（见下）
4. 仓库已推送 `.github/workflows/ios.yml`

## 准备证书（在有 Mac 或同事 Mac 上做一次）

### 1. 导出 .p12

- Keychain / Xcode → 导出 **Apple Distribution**（上架/Ad Hoc）或 **Apple Development**（仅开发）为 `.p12`，设密码。

### 2. 下载 .mobileprovision

在 [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/profiles/list) 创建：

| 你要的包 | Profile 类型 | Workflow 里选 |
|---------|--------------|---------------|
| 指定设备安装 | Ad Hoc | `ad-hoc` |
| TestFlight / App Store | App Store | `app-store` |
| 插线调试 | Development | `development` |

Bundle ID 必须是 `com.contractbeast.contractBeast`。Ad Hoc 需登记设备 UDID。

### 3. 在 Windows 上转 Base64

仓库脚本（在项目根目录）：

```powershell
.\tool\encode-ios-secrets.ps1 -P12Path "C:\path\cert.p12" -ProfilePath "C:\path\app.mobileprovision"
```

会打印三段 Base64，复制到 GitHub Secrets（勿提交文件）。

## 配置仓库 Secrets

路径：GitHub 仓库 → **Settings → Secrets and variables → Actions**

| Secret 名 | 内容 |
|-----------|------|
| `BUILD_CERTIFICATE_BASE64` | `.p12` 的 Base64 |
| `P12_PASSWORD` | 导出 p12 时的密码 |
| `BUILD_PROVISION_PROFILE_BASE64` | `.mobileprovision` 的 Base64 |
| `APPLE_TEAM_ID` | 团队 ID（10 位，开发者账号 Membership 页） |
| `KEYCHAIN_PASSWORD` | 可选；不填则每次随机 |

## 运行构建

1. **Actions → iOS Build → Run workflow**
2. 选择 `export_method`（需与描述文件类型一致）
3. 需要挂 Release 时勾选 `upload_release`，可填 `tag_name`（如 `v1.6.0`）
4. 结束后在该次 run 的 **Artifacts** 下载 `契约兽-x.y.z.ipa`

## 费用提醒

私有仓的 **macOS runner 按分钟计费**，免费额度很少。建议：

- 用 `workflow_dispatch` 手动触发，避免每次 push 都打 iOS
- 证书过期前不要反复试跑；先在本地 Mac 验证签名配置

## 常见失败

| 现象 | 处理 |
|------|------|
| 缺少 Secret | 按上表补全 |
| Code signing error | Profile 类型与 `export_method`、Bundle ID、证书不匹配 |
| Ad Hoc 装不上 | 设备 UDID 未加入 Profile，重新导出并更新 Secret |
| No IPA found | 看归档日志；多为签名或 ExportOptions |

## 与 Android 分发的关系

- Android APK：发到本仓 `contract-beast` 的 GitHub Releases
- iOS IPA：默认留在本私有仓 Artifact / Release；上架需 App Store Connect（可后续再加上传步骤）
