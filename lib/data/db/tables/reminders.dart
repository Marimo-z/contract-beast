import 'package:drift/drift.dart';

import 'pets.dart';

class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get petId => integer().references(Pets, #id)();
  TextColumn get eventTypeCode => text()();
  IntColumn get intervalDays => integer()();
  /// 逻辑到期日（逾期不自动跳过）
  DateTimeColumn get nextDueDate => dateTime()();
  IntColumn get remindHour => integer().withDefault(const Constant(9))();
  IntColumn get remindMinute => integer().withDefault(const Constant(0))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get title => text().nullable()();
  /// 延期到该日 0 点前不再催促（待办仍算逾期）
  DateTimeColumn get snoozeUntil => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
