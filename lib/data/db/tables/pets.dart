import 'package:drift/drift.dart';

class Pets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  TextColumn get species => text().withDefault(const Constant(''))();
  TextColumn get breed => text().nullable()();
  TextColumn get gender => text().withDefault(const Constant('unknown'))();
  DateTimeColumn get birthday => dateTime().nullable()();
  DateTimeColumn get adoptedAt => dateTime().nullable()();
  TextColumn get avatarPath => text().nullable()();
  /// 本地矢量图标 id（见 AvatarCatalog）
  TextColumn get avatarIconId => text().nullable()();
  /// 背景色板 id（见 AvatarCatalog）
  TextColumn get avatarBgId => text().nullable()();
  TextColumn get note => text().nullable()();
  /// 性格字典 code（见 PersonalityDict）
  TextColumn get personality => text().nullable()();
  /// 好感度 0–100
  IntColumn get affinity => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
