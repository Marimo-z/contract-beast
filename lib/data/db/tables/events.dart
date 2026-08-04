import 'package:drift/drift.dart';

import 'event_types.dart';
import 'pets.dart';

class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get petId => integer().references(Pets, #id)();
  IntColumn get eventTypeId => integer().references(EventTypes, #id)();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get summary => text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
}
