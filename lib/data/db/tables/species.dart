import 'package:drift/drift.dart';

/// 可管理的物种（系统预置 + 用户自定义）
@DataClassName('SpeciesRow')
class Species extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().unique()();
  TextColumn get name => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  /// 隐藏后不出现在建档等下拉框中，物种管理里仍可见
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  /// 自定义默认头像（相对路径 media/species/...）；预置物种为空时用内置剪影
  TextColumn get defaultAvatarPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
