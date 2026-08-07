import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/event_icons/event_icon_catalog.dart';
import 'tables/event_types.dart';
import 'tables/events.dart';
import 'tables/expenses.dart';
import 'tables/pet_album_photos.dart';
import 'tables/pets.dart';
import 'tables/reminders.dart';
import 'tables/settings.dart';
import 'tables/species.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Pets,
    EventTypes,
    Events,
    Settings,
    Species,
    Reminders,
    Expenses,
    PetAlbumPhotos,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'contract_beast');
  }

  @override
  int get schemaVersion => 13;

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
          if (from < 6) {
            final now = DateTime.now();
            await _seedSpecies(now);
            await _seedSpeciesEventTypes(now);
          }
          if (from < 7) {
            await m.addColumn(species, species.isHidden);
            await m.addColumn(eventTypes, eventTypes.sortOrder);
            final now = DateTime.now();
            await _seedSpecies(now);
            await _syncSystemSpeciesSort(now);
            await _seedSpeciesEventTypes(now);
            await _backfillEventTypeSortOrders(now);
          }
          if (from < 8) {
            await m.addColumn(pets, pets.sortOrder);
            await _backfillPetSortOrders();
          }
          if (from < 9) {
            await m.createTable(expenses);
          }
          if (from < 10) {
            await m.addColumn(species, species.defaultAvatarPath);
          }
          if (from < 11) {
            await m.addColumn(pets, pets.avatarIconId);
            await m.addColumn(pets, pets.avatarBgId);
            await m.addColumn(species, species.avatarIconId);
            await m.addColumn(species, species.avatarBgId);
            await _backfillSpeciesAvatarStyle(DateTime.now());
          }
          if (from < 12) {
            await m.addColumn(pets, pets.personality);
            await m.addColumn(pets, pets.affinity);
            await m.createTable(petAlbumPhotos);
            final now = DateTime.now();
            await _seedSpeciesEventTypes(now);
          }
          if (from < 13) {
            await _migrateEventIconsToCatalog(DateTime.now());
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
          icon: const Value('sticky_note'),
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
            icon: const Value('sticky_note'),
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
          isHidden: const Value(false),
          avatarIconId: Value(item.code),
          avatarBgId: const Value('parchment'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// 预置物种回填默认图标与羊皮纸底（仅空字段）
  Future<void> _backfillSpeciesAvatarStyle(DateTime now) async {
    for (final item in SpeciesDict.items) {
      final row = await (select(species)..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      if (row == null) continue;
      await (update(species)..where((t) => t.id.equals(row.id))).write(
        SpeciesCompanion(
          avatarIconId: Value(row.avatarIconId ?? item.code),
          avatarBgId: Value(row.avatarBgId ?? 'parchment'),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// 按字典刷新系统物种排序（不改名称 / 隐藏状态）
  Future<void> _syncSystemSpeciesSort(DateTime now) async {
    for (final item in SpeciesDict.items) {
      await (update(species)..where((t) => t.code.equals(item.code))).write(
        SpeciesCompanion(
          sortOrder: Value(item.sort),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<void> _seedEventTypes(DateTime now) async {
    var order = 10;
    for (final item in EventTypeDict.items) {
      final exists = await (select(eventTypes)
            ..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      if (exists != null) {
        order += 10;
        continue;
      }
      await into(eventTypes).insert(
        EventTypesCompanion.insert(
          code: item.code,
          name: item.label,
          icon: Value(item.icon),
          color: Value(item.colorToken),
          isSystem: const Value(true),
          sortOrder: Value(order),
          schemaJson: const Value('{}'),
          createdAt: now,
          updatedAt: now,
        ),
      );
      order += 10;
    }
  }

  /// 物种默认自定义事件（可在「自定义事件类型」中改删）
  Future<void> _seedSpeciesEventTypes(DateTime now) async {
    final counters = <String, int>{};
    for (final item in SpeciesEventTypeDict.items) {
      final exists = await (select(eventTypes)
            ..where((t) => t.code.equals(item.code)))
          .getSingleOrNull();
      final next = (counters[item.speciesCode] ?? 0) + 10;
      counters[item.speciesCode] = next;
      if (exists != null) continue;
      await into(eventTypes).insert(
        EventTypesCompanion.insert(
          code: item.code,
          name: item.name,
          icon: Value(item.icon),
          color: const Value('stamp.archived'),
          isSystem: const Value(false),
          speciesCode: Value(item.speciesCode),
          sortOrder: Value(next),
          schemaJson: const Value('{}'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  /// 旧数据：按 id 为同物种自定义类型补 sortOrder
  Future<void> _backfillEventTypeSortOrders(DateTime now) async {
    final customs = await (select(eventTypes)
          ..where((t) => t.isSystem.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final counters = <String, int>{};
    for (final row in customs) {
      final key = row.speciesCode ?? '';
      final next = (counters[key] ?? 0) + 10;
      counters[key] = next;
      if (row.sortOrder == next) continue;
      await (update(eventTypes)..where((t) => t.id.equals(row.id))).write(
        EventTypesCompanion(
          sortOrder: Value(next),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// 旧宠物列表：按最近更新倒序写入 sortOrder，保证迁移后仍接近「新近在前」
  Future<void> _backfillPetSortOrders() async {
    final rows = await (select(pets)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
    final now = DateTime.now();
    for (var i = 0; i < rows.length; i++) {
      final next = (i + 1) * 10;
      if (rows[i].sortOrder == next) continue;
      await (update(pets)..where((t) => t.id.equals(rows[i].id))).write(
        PetsCompanion(
          sortOrder: Value(next),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Material 图标名 → 本地 EventIconCatalog SVG id（含消毒 spray_can 等）
  Future<void> _migrateEventIconsToCatalog(DateTime now) async {
    final rows = await select(eventTypes).get();
    for (final row in rows) {
      final next = EventIconCatalog.resolve(icon: row.icon, code: row.code);
      if (row.icon == next) continue;
      await (update(eventTypes)..where((t) => t.id.equals(row.id))).write(
        EventTypesCompanion(
          icon: Value(next),
          updatedAt: Value(now),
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
