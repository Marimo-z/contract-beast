# 契约兽

本地优先的宠物档案与事件记录 App。  
为任意物种建立对象档案，记录喂食、体重、护理、医疗与日程待办；数据存于本机，可导出 zip 备份（含头像）。不登录，不上云。

视觉方向：复古档案 / SCP 收容文档排版，支持明暗主题。

宣传页（静态）：见 [`site/`](site/) — 线上 https://beast.marimo.top/  
源码与 Releases：https://github.com/Marimo-z/contract-beast

---

## 功能概览

底部导航：**首页 / 日程 / 宠物 / 统计 / 我的**

| 模块 | 说明 |
|------|------|
| 首页 | 收容对象卡片、快捷记录、最近事件 |
| 日程 | 月历（事件绿点 / 待办红点）、循环待办、完成填表、延期、本地通知 |
| 宠物 | 档案库、建档/编辑、归档、单宠详情与事件日志 |
| 统计 | 档案 / 记录 / 花销分类图表（折线趋势、饼图构成等） |
| 我的 | 主题/单位/日期、物种管理、zip 备份、检查更新（GitHub）、更新说明、关于 |

---

## 技术栈

- Flutter + Riverpod + go_router
- Drift (SQLite) 本地存储
- fl_chart 统计图表
- flutter_local_notifications 日程提醒（仅 Android / iOS）

当前版本见 `pubspec.yaml` 的 `version` 字段（格式：`主.次.补丁+构建号`，如 `1.0.1+2`）。

---

## 环境要求

- Flutter SDK（建议本机路径：`C:\Work\Tools\flutter`）
- Android SDK（真机或模拟器）
- Windows 可本地跑桌面端；**系统通知仅 Android / iOS 生效**

---

## 本地开发

```powershell
$env:Path = "C:\Work\Tools\flutter\bin;" + $env:Path
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"

cd C:\Work\Project\contract-beast
flutter pub get

# 修改 Drift 表结构后需要重新生成
dart run build_runner build --delete-conflicting-outputs

flutter run
# 指定设备
flutter devices
flutter run -d <deviceId>
```

常用检查：

```powershell
flutter analyze
flutter test
```

---

## 打包正式版 APK

### 1. 确认版本号

同时修改两处（保持一致）：

1. `pubspec.yaml` → `version: x.y.z+build`
2. `lib/core/constants/app_constants.dart` → `appVersion` / `appBuild`

示例：

```yaml
# pubspec.yaml
version: 1.0.2+3
```

```dart
// app_constants.dart
static const appVersion = '1.0.2';
static const appBuild = '3';
```

### 2. 构建 Release

```powershell
$env:Path = "C:\Work\Tools\flutter\bin;" + $env:Path
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"

flutter build apk --release
```

产物默认路径：

```text
build\app\outputs\flutter-apk\app-release.apk
```

### 3. 按版本命名拷贝到 dist

```powershell
New-Item -ItemType Directory -Force -Path dist | Out-Null
Copy-Item -Force `
  build\app\outputs\flutter-apk\app-release.apk `
  "dist\契约兽-1.0.2.apk"
```

约定：

| 类型 | 命名示例 |
|------|----------|
| 正式版 | `契约兽-1.0.2.apk` |
| 调试版（可选） | `契约兽-1.0.2-debug.apk` |

`dist/` 已加入 `.gitignore`，APK 不入库。

### 4. 提交、推送与 GitHub 发版

完整流程见项目 Skill：[`.cursor/skills/release-apk/SKILL.md`](.cursor/skills/release-apk/SKILL.md)

摘要：

1. 改代码 → `flutter analyze` / 必要测试  
2. 升版本号（`pubspec.yaml` + `app_constants.dart`）  
3. 更新 README「更新公告」与 `lib/core/changelog/app_changelog.dart`  
4. 更新 `site/releases.json` 与下载兜底链接  
5. `git commit` 并 `git push`  
6. `flutter build apk --release`，拷贝为 `dist/契约兽-x.y.z.apk` / `dist/contract-beast-x.y.z.apk`  
7. 在本仓创建 Release（tag `vX.Y.Z`），上传 APK（建议资源名 `contract-beast-x.y.z.apk`）

---

## 打包 iOS（GitHub Actions）

Windows 无法本地打 IPA。本仓用 GitHub Actions（macOS）云构建：

1. 配置 Apple 证书相关 Secrets（见 [`docs/IOS_GITHUB_ACTIONS.md`](docs/IOS_GITHUB_ACTIONS.md)）
2. Actions → **iOS Build** → Run workflow
3. 从 Artifacts 下载 `契约兽-x.y.z.ipa`

辅助编码脚本：`tool/encode-ios-secrets.ps1`

---

## 版本升级规范

采用语义化版本：`MAJOR.MINOR.PATCH+BUILD`

| 变更类型 | 如何升 | 示例 |
|----------|--------|------|
| 修复、文案、小优化 | PATCH + BUILD | `1.0.1+2` → `1.0.2+3` |
| 新功能、Tab/模块级改动 | MINOR + BUILD | `1.0.2+3` → `1.1.0+4` |
| 不兼容变更（数据迁移大改等） | MAJOR + BUILD | `1.1.0+4` → `2.0.0+5` |

说明：

- `+BUILD`（构建号）**每次发包都递增**，便于区分同版本号的不同构建。
- Drift `schemaVersion` 若有表结构变更，需写迁移；与 App 展示版本号独立。
- 关于页展示的是 `AppConstants.appVersion` / `appBuild`，务必与 `pubspec.yaml` 同步。

数据库迁移检查清单：

1. 修改 `lib/data/db/tables/` 或 schema  
2. 提高 `AppDatabase.schemaVersion`  
3. 在 `onUpgrade` 写迁移逻辑  
4. `dart run build_runner build --delete-conflicting-outputs`  
5. 真机验证旧库升级路径  

---

## 更新公告

按版本倒序记录，发版时在本节顶部追加。面向用户的说明以 App 内为准（`lib/core/changelog/app_changelog.dart`）。

### 1.8.1（2026-12-10）

**构建号：** `+15` · 产物：`dist/契约兽-1.8.1.apk` · 官网与分发：[contract-beast](https://github.com/Marimo-z/contract-beast)

- **开源合一**：源码、官网与 Releases 都在本仓；检查更新改指 `contract-beast`
- **官网**：下载直链 APK，历史版本读 `site/releases.json`

### 1.8.0（2026-09-09）

**构建号：** `+14` · 产物：`dist/契约兽-1.8.0.apk` · 官网与分发：[contract-beast](https://github.com/Marimo-z/contract-beast)

- **底部选择器**：全 App 下拉改为底部抽屉列表，长列表可滚动，不再撑高表单
- **时区**：默认 Asia/Shanghai，可在「我的」切换常用世界时区；待办通知按该时区排程
- **待办通知**：仅在设定时刻提醒；已到期按日重复直到完成；避免短延迟导致频繁弹窗
- **选图**：兼容 file_picker 12 返回列表 API

### 1.7.0（2026-08-08）

**构建号：** `+13` · 产物：`dist/契约兽-1.7.0.apk` · 官网与分发：[contract-beast](https://github.com/Marimo-z/contract-beast)

- **自定义事件图标**：本地 Lucide 镂空图标库（36 枚），新增/编辑类型可选；消毒改为喷雾罐图标
- **检查更新**：真正查询 GitHub Releases 最新版，可跳转下载 APK；正式包补 INTERNET 权限
- **文案**：关于介绍与全部更新说明改为用户视角
- **详情页**：头像右侧空字段显示 `-`；头像与状态条间距固定不重叠
- **物种头像库**：警戒、爪印调到前两位
- **备份**：导出/导入事件类型图标 id 规范化（兼容旧 Material 名）

### 1.6.0（2026-08-07）

**构建号：** `+12` · 产物：`dist/契约兽-1.6.0.apk` · 官网与分发：[contract-beast](https://github.com/Marimo-z/contract-beast)

- **性格**：建档/编辑可选性格（Lucide 线框图标）；新增「神经」
- **好感度**：记事件按类型加分（自定义 +2），上限 100；「我的」可关闭累计与爱心显示
- **卡片 / 列表**：首页卡恢复分割线与年龄；宠物页状态（存活/归档/死亡）与物种筛选；详情封条头像与信息排序
- **相册**：宠物页入口；全部 / 按宠 / 按物种；上传删除；zip 备份含相册
- **我的**：主题改为标题旁分段/图标切换；好感与体重单位同行
- **宣传站**：`site/` 静态页（介绍 / 下载最新 APK），可 Pages 托管
- **物种事件**：扩充默认自定义事件（如蛇「换垫料」等），升级库自动补种

### 1.5.0（2026-08-06）

**构建号：** `+11` · 产物：`dist/契约兽-1.5.0.apk`

- **隐私**：首次进入须签署隐私政策（不收集用户数据）；「我的 → 关于」可随时查阅
- **打赏**：关于页支付宝轻量打赏（预设金额 / 自定义，跳转支付宝付款）
- **引导**：物种选择文案简化
- **首页**：去掉「查看全部时间线」按钮（「最近记录 → 全部」仍可进时间线）

### 1.4.0（2026-08-06）

**构建号：** `+10` · 产物：`dist/契约兽-1.4.0.apk`

- **头像**：物种/宠物图标库 + 底色搭配；上传照片走档案框；图标库默认三行可展开；语义图标扩充
- **统计**：顶部分类「档案 / 记录 / 花销」；区间「周 / 月 / 年 / 历史」；多宠体重折线；记录与花销趋势折线；顶栏固定
- **备份**：仅支持 zip（`data.json` + `media/**`），移除裸 JSON 导入
- **我的**：物种管理改分类镂空图标；关于署名 Marimo + GitHub 跳转；清除缓存覆盖临时目录与残留备份包
- 清理未上线阶段的旧色板兼容与无用物种剪影封装

### 1.3.0（2026-08-06）

**构建号：** `+8` · 产物：`dist/契约兽-1.3.0.apk`

- 统计页「账本」：按宠物记录花销（分类 / 金额 / 日期 / 备注），列表筛选与合计；纳入备份
- 统计页「图表」：可开关概览与各图表区块，默认全部显示
- **修复**：待办系统通知改为设定时刻每天只提醒一次（去掉「+1 分钟」反复排程）
- 宠物页：昵称搜索与物种下拉等宽同行；物种下拉仅未隐藏项
- 新建待办：间隔天数加减按钮改为与输入框等高的正方形
- 详情底栏「编辑档案」文案改为「编辑」

### 1.2.0（2026-08-05）

**构建号：** `+7` · 产物：`dist/契约兽-1.2.0.apk`

- 首次进入物种选择引导；物种可隐藏 / 拖动排序；自定义事件类型可拖排序
- 预置物种扩充（仓鼠、兔、豚鼠、刺猬、鱼、美西螈、蛙、蜥蜴、蜘蛛、寄居蟹等）并优化默认顺序
- 记录事件：选定宠物 + 类型后自动填充上一次字段与备注
- 新建待办：默认间隔 `0`（一次性完成后关闭）；右侧加减按钮
- 「我的」：清除缓存；主题与体重单位同一行
- 物种管理 / 自定义事件：新增入口改到顶栏，去掉悬浮按钮；修复拖动时底部白边

### 1.1.0（2026-08-05）

**构建号：** `+6` · 产物：`dist/契约兽-1.1.0.apk`

- 自定义底部导航：中间「宠物」圆形上凸；选中态实色墨绿，对比度提升
- 宠物状态：`存活` / `归档` / `死亡`（绿 / 灰 / 铁锈红）；编辑页可改状态
- 归档或死亡后详情底栏同行出现「删除」（硬删宠物及事件、待办）
- 顶栏描边按钮加高；首页「建档」改为描边 + 图标并加高
- Tab 栏贴底、圆钮无阴影，避免整条栏被抬高留白

### 1.0.2（2026-08-05）

**构建号：** `+5` · 产物：`dist/契约兽-1.0.2.apk`

- **修复**：宠物列表档案卡在纵向列表中高度无界导致不渲染（`ArchiveCard` + `IntrinsicHeight`）
- 宠物 / 日程去掉悬浮新建按钮，入口挪到顶栏（待办二级页顶栏「新建待办」）
- 日程：顶栏补副标题；月历不再固定，整页与日详情一起滚动
- 首页顶栏右侧增加品牌 Logo；资源目录 `assets/branding/`
- 切换底部 Tab 时清掉宠物 / 我的分支的二级栈，再点当前 Tab 也回主页
- 修复「我的」设置面板 `ListTile` 水波纹被不透明 Container 挡住的调试异常

### 1.0.1（2026-08-05）

**构建号：** `+3` · 产物：`dist/契约兽-1.0.1.apk`

- 新增底部 **统计** Tab；顺序：首页 / 日程 / 宠物 / 统计 / 我的  
- 统计：记录趋势、事件类型、物种构成、年龄分布与名册、体重走势  
- 修复日程「延期一天」：红点、日详情、通知按有效提醒日排程；逾期尽快提醒  
- 完成待办改为进入事件表单填写后再推进  
- 首页收容卡片：名称+性别图标、物种·品种一行、统一高度  
- 宠物详情：近期状态含自定义类型；空备注隐藏模块  
- **「我的」页重排**：选项芯片、统一面板；检查更新、更新公告；关于文案口语化  
- App 内更新公告与 README 同步维护（`lib/core/changelog/app_changelog.dart`）  
- 依赖：`share_plus` / `file_picker` 升级以兼容 AGP Built-in Kotlin  

### 1.0.0（2026-08-05）

**构建号：** `+1` · 产物：`dist/契约兽-1.0.0.apk`

- MVP 正式版：宠物档案、事件记录、快捷记录、物种与自定义事件类型  
- 日程月历 + 循环待办 + Android 本地通知  
- 数据可导出备份（现为 zip）、明暗主题、复古档案 UI  
- 应用名「契约兽」与档案戳图标  

---

## 目录速览

```text
lib/
  app/                 # 主题、路由
  core/                # 字典、常量、工具
  data/                # Drift 表、仓库、备份
  features/            # 首页 / 日程 / 宠物 / 统计 / 设置 / 事件
  services/            # 本地通知等
  shared/widgets/      # 档案卡、顶栏、时间线条目等
docs/                  # 设计规格与任务文档
dist/                  # 本地正式 APK（不入库）
```

- App 内更新公告：`lib/core/changelog/app_changelog.dart`（与本节同步）
- 产品设计：`docs/superpowers/specs/2026-06-28-contract-beast-design.md`
- UI / IA：`docs/superpowers/specs/2026-08-04-contract-beast-ui-ia-design.md`

---

## 许可

私有项目，未声明开源协议前请勿外传源码与正式包。
