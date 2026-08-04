import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import 'tables/event_types.dart';
import 'tables/events.dart';
import 'tables/pets.dart';
import 'tables/settings.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Pets, EventTypes, Events, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'contract_beast');
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedSystemData();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> seedSystemData() async {
    final now = DateTime.now();
    for (final item in EventTypeDict.items) {
      await into(eventTypes).insert(
        EventTypesCompanion.insert(
          code: item.code,
          name: item.label,
          icon: Value(item.icon),
          color: Value(item.colorToken),
          isSystem: const Value(true),
          schemaJson: const Value('{}'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await into(settings).insert(
      SettingsCompanion.insert(
        key: AppConstants.settingThemeMode,
        value: ThemeModeDict.light,
        updatedAt: now,
      ),
    );
    await into(settings).insert(
      SettingsCompanion.insert(
        key: AppConstants.settingWeightUnit,
        value: 'g',
        updatedAt: now,
      ),
    );
    await into(settings).insert(
      SettingsCompanion.insert(
        key: AppConstants.settingDateFormat,
        value: 'yyyy-MM-dd',
        updatedAt: now,
      ),
    );
  }
}
