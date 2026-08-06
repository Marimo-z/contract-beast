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
  TextColumn get note => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
