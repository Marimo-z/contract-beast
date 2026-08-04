# 任务：契约兽 MVP 首版开发

**状态**: 🟢 进行中  
**创建时间**: 2026-08-04  
**更新时间**: 2026-08-04  
**规格**: `docs/superpowers/specs/2026-08-04-contract-beast-ui-ia-design.md` + `2026-06-28-contract-beast-design.md`

---

## 计划契约头

- **目标**：落地本地优先的契约兽 Flutter App（四 Tab + SCP 档案风 + 明暗主题 + 宠物/事件/备份）
- **架构**：feature-first；UI → Riverpod → Repository → Drift/SQLite；主题 Token + 字典驱动组件
- **技术栈**：Flutter / Dart / Riverpod / go_router / Drift / freezed / path_provider
- **端支持**：Android + iOS（一套代码）

### 文件清单（阶段 1 核心）

| 文件 | 操作 | 负责什么 |
|------|------|----------|
| `pubspec.yaml` | 新增 | 依赖声明 |
| `lib/main.dart` | 新增 | 入口、ProviderScope |
| `lib/app/app.dart` | 新增 | MaterialApp.router + 主题 |
| `lib/app/router.dart` | 新增 | go_router 四 Tab + 二级页 |
| `lib/app/theme/app_colors.dart` | 新增 | 明暗 Token |
| `lib/app/theme/app_theme.dart` | 新增 | ThemeData |
| `lib/core/dicts/*.dart` | 新增 | 物种/性别/状态/事件类型等字典 |
| `lib/data/db/app_database.dart` | 新增 | Drift 库与表 |
| `lib/data/db/tables/*.dart` | 新增 | pets/event_types/events/settings |
| `lib/shared/widgets/*.dart` | 新增 | FileHeaderBar 等共享组件 |

---

## 实现步骤

- [ ] 1. 安装 Flutter SDK 并 `flutter create` 工程（类型：环境）
  - 步骤：安装 SDK → PATH → `flutter create . --org com.contractbeast --project-name contract_beast` → `flutter pub get`
  - 验证：`flutter doctor`；`flutter analyze` 无阻塞错误
  - 依赖：无

- [ ] 2. 接入依赖与目录骨架（类型：骨架）
  - 文件：`pubspec.yaml`、`lib/app|core|data|features|shared/`
  - 步骤：添加 flutter_riverpod、go_router、drift、drift_flutter、sqlite3_flutter_libs、path_provider、path、freezed_annotation、json_annotation；dev: drift_dev、build_runner、freezed、json_serializable
  - 验证：`flutter pub get` 成功
  - 依赖：1

- [ ] 3. 主题 Token + 明暗切换（类型：骨架）
  - 文件：`lib/app/theme/*`、`lib/features/settings/theme_notifier.dart`
  - 步骤：实现规格中的 Token；Settings 存 theme_mode；我的页可切换
  - 验证：明暗切换后顶栏/卡片色正确
  - 依赖：2

- [ ] 4. 字典种子（类型：配置）
  - 文件：`lib/core/dicts/`
  - 步骤：species/gender/pet_status/event_type/weight_unit/date_format/theme_mode
  - 验证：DictSelect 能列出系统事件类型
  - 依赖：2

- [ ] 5. Drift 表结构 + 系统事件类型种子（类型：骨架）
  - 文件：`lib/data/db/`
  - 步骤：pets、event_types、events、settings；启动时种子系统事件类型；migration v1
  - 验证：`dart run build_runner build`；冷启动有 6 类系统事件
  - 依赖：2

- [ ] 6. 路由壳：四 Tab + 二级路由占位（类型：骨架）
  - 文件：`lib/app/router.dart`、`lib/features/*/pages/*`
  - 步骤：StatefulShellRoute 四 Tab；二级：pet detail/form、event form/detail
  - 验证：底栏切换正常；二级页可进可退
  - 依赖：2

- [ ] 7. 共享组件首批（类型：骨架）
  - 文件：`lib/shared/widgets/`
  - 步骤：FileHeaderBar、ObjectClassStamp、ArchiveCard、SectionBlock、TimelineEntry、QuickRecordRow、EmptyDossier
  - 验证：首页占位用组件拼出 SCP 风格骨架
  - 依赖：3,4

- [ ] 8. 宠物 Repository + CRUD 页（类型：功能）
  - 文件：`lib/data/repositories/pet_repository.dart`、`lib/features/pets/`
  - 步骤：增改归档列表；编号 CB-xxx；表单 DictSelect
  - 验证：3 分钟内可建第一只宠
  - 依赖：5,6,7

- [ ] 9. 事件 Repository + 新增/详情（类型：功能）
  - 文件：`lib/data/repositories/event_repository.dart`、`lib/features/events/`
  - 步骤：按类型动态字段；summary 生成；软删确认
  - 验证：首页快捷 10 秒记一笔
  - 依赖：5,8

- [ ] 10. 首页 / 单宠详情 / 时间线（类型：功能）
  - 文件：`lib/features/home|pets|timeline/`
  - 步骤：按规格拼装；筛选；最近状态
  - 验证：验收标准中状态可见、时间线可回看
  - 依赖：8,9

- [ ] 11. 我的：主题/单位/JSON 导入导出/自定义类型（类型：功能）
  - 文件：`lib/features/settings/`
  - 步骤：导出导入 upsert；自定义事件类型管理
  - 验证：导出后再导入数据完整
  - 依赖：5,8,9

- [ ] 12. 空状态、确认、基础测试（类型：收尾）
  - 验证：空页有唯一 CTA；关键路径 widget/单元测试
  - 依赖：10,11

---

## 当前进度

- [x] 1. 安装 Flutter SDK 并 `flutter create`
- [x] 2. 接入依赖与目录骨架
- [x] 3. 主题 Token + 明暗切换
- [x] 4. 字典种子
- [x] 5. Drift 表结构 + 系统事件类型种子
- [x] 6. 路由壳：四 Tab + 二级路由
- [x] 7. 共享组件首批
- [x] 8. 宠物 Repository + CRUD 页
- [x] 9. 事件 Repository + 新增/详情
- [x] 10. 首页 / 单宠详情 / 时间线
- [x] 11. JSON 导入导出 / 自定义事件类型 / 体重单位设置
- [ ] 12. 空状态与测试收尾加固

**说明**：阶段 4（备份/设置/自定义类型）已完成；下一阶段收尾与测试。
