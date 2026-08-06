import 'package:drift/drift.dart';

import 'pets.dart';

/// 宠物花销账本
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get petId => integer().references(Pets, #id)();
  /// 分类 code，见 ExpenseCategoryDict
  TextColumn get category => text()();
  /// 金额（元）
  RealColumn get amount => real()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
