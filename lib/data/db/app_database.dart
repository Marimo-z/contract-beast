import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import 'tables/event_types.dart';
import 'tables/events.dart';
import 'tables/pets.dart';
import 'tables/reminders.dart';
import 'tables/settings.dart';
import 'tables/species.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Pets, EventTypes, Events, Settings, Species, Reminders])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'contract_beast');
  }

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedSystemData();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(species);
            await m.addColumn(eventTypes, eventTypes.speciesCode);
            await _migrateV2Data();
          }
          if (from < 3) {
            await _seedSpeciesEventTypes(DateTime.now());
          }
          if (from < 4) {
            await m.createTable(reminders);
          }
          if (from < 5) {
            final now = DateTime.now();
            await _seedEventTypes(now);
            await _seedSpeciesEventTypes(now);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> seedSystemData() async {
    final now = DateTime.now();
    await _seedSpecies(now);
    await _seedEventTypes(now);
    await _seedSpeciesEventTypes(now);
    await _seedSettings(now);
  }

  Future<void> _migrateV2Data() async {
    final now = DateTime.now();
    await _seedSpecies(now);

    // 旧系统「自定义」改为「其他」
    final oldCustom = await (select(eventTypes)
          ..where((t) => t.code.equals('custom') & t.isSystem.equals(true)))
        .getSingleOrNull();
    if (oldCustom != null) {
      await (update(eventTypes)..where((t) => t.id.equals(oldCustom.id))).write(
        EventTypesCompanion(
          code: const Value(EventTypeDict.other),
          name: const Value('其他'),
          icon: const Value('more_horiz'),
          updatedAt: Value(now),
        ),
      );
    } else {
      final other = await (select(eventTypes)
            ..where((t) => t.code.equals(EventTypeDict.other)))
          .getSingleOrNull();
      if (other == null) {
        await into(eventTypes).insert(
          EventTypesCompanion.insert(
            code: EventTypeDict.other,
            name: '其他',
            icon: const Value('more_horiz'),
            color: const Value('stamp.archived'),
            isSystem: const Value(true),
            schemaJson: const Value('{}'),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }
  }

  Future<void> _seedSpecies(DateTime now) async {
    for (final item in SpeciesDict.items) {
      final exists = await (select(species)..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      if (exists != null) continue;
      await into(species).insert(
        SpeciesCompanion.insert(
          code: item.code,
          name: item.label,
          isSystem: const Value(true),
          sortOrder: Value(item.sort),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> _seedEventTypes(DateTime now) async {
    for (final item in EventTypeDict.items) {
      final exists = await (select(eventTypes)
            ..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      if (exists != null) continue;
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
  }

  /// 物种默认自定义事件（可在「自定义事件类型」中改删）
  Future<void> _seedSpeciesEventTypes(DateTime now) async {
    for (final item in SpeciesEventTypeDict.items) {
      final exists = await (select(eventTypes)
            ..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      if (exists != null) continue;
      await into(eventTypes).insert(
        EventTypesCompanion.insert(
          code: item.code,
          name: item.name,
          icon: Value(item.icon),
          color: const Value('stamp.archived'),
          isSystem: const Value(false),
          speciesCode: Value(item.speciesCode),
          schemaJson: const Value('{}'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> _seedSettings(DateTime now) async {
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
