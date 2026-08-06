import 'package:drift/drift.dart';

import '../../services/pet_avatar_storage.dart';
import '../db/app_database.dart';

class SpeciesRepository {
  SpeciesRepository(this._db);

  final AppDatabase _db;

  Stream<List<SpeciesRow>> watchAll() {
    return (_db.select(_db.species)
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  /// 建档等下拉：仅未隐藏
  Stream<List<SpeciesRow>> watchVisible() {
    return (_db.select(_db.species)
          ..where((t) => t.isHidden.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<List<SpeciesRow>> all() {
    return (_db.select(_db.species)
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<List<SpeciesRow>> visible() {
    return (_db.select(_db.species)
          ..where((t) => t.isHidden.equals(false))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<SpeciesRow?> byCode(String code) {
    return (_db.select(_db.species)..where((t) => t.code.equals(code)))
        .getSingleOrNull();
  }

  Future<int> create({required String name}) async {
    final now = DateTime.now();
    final code = 'species_${now.millisecondsSinceEpoch}';
    final maxSort = await (_db.select(_db.species)
          ..orderBy([(t) => OrderingTerm.desc(t.sortOrder)])
          ..limit(1))
        .getSingleOrNull();
    final sort = (maxSort?.sortOrder ?? 1000) + 10;
    return _db.into(_db.species).insert(
          SpeciesCompanion.insert(
            code: code,
            name: name.trim(),
            isSystem: const Value(false),
            sortOrder: Value(sort),
            isHidden: const Value(false),
            avatarIconId: const Value('warning'),
            avatarBgId: const Value('parchment'),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> rename(int id, String name) async {
    final row = await (_db.select(_db.species)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) throw StateError('物种不存在');
    await (_db.update(_db.species)..where((t) => t.id.equals(id))).write(
      SpeciesCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setHidden(int id, bool hidden) async {
    await (_db.update(_db.species)..where((t) => t.id.equals(id))).write(
      SpeciesCompanion(
        isHidden: Value(hidden),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setDefaultAvatarPath(int id, String? path) async {
    await (_db.update(_db.species)..where((t) => t.id.equals(id))).write(
      SpeciesCompanion(
        defaultAvatarPath: Value(path),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setAvatarStyle(
    int id, {
    String? iconId,
    String? bgId,
  }) async {
    await (_db.update(_db.species)..where((t) => t.id.equals(id))).write(
      SpeciesCompanion(
        avatarIconId: Value(iconId),
        avatarBgId: Value(bgId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// 按列表顺序重写 sortOrder（10, 20, …）
  Future<void> reorder(List<int> orderedIds) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.species)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(
          SpeciesCompanion(
            sortOrder: Value((i + 1) * 10),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// 引导页：选中的显示，其余隐藏
  Future<void> applyOnboardingSelection(Set<String> visibleCodes) async {
    final now = DateTime.now();
    final rows = await all();
    await _db.transaction(() async {
      for (final row in rows) {
        final hide = visibleCodes.isNotEmpty && !visibleCodes.contains(row.code);
        if (row.isHidden == hide) continue;
        await (_db.update(_db.species)..where((t) => t.id.equals(row.id)))
            .write(
          SpeciesCompanion(
            isHidden: Value(hide),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> delete(int id) async {
    final row = await (_db.select(_db.species)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;

    final usedPets = await (_db.select(_db.pets)
          ..where((t) => t.species.equals(row.code))
          ..limit(1))
        .get();
    if (usedPets.isNotEmpty) {
      throw StateError('仍有宠物使用该物种，无法删除');
    }

    final boundTypes = await (_db.select(_db.eventTypes)
          ..where((t) => t.speciesCode.equals(row.code)))
        .get();
    for (final type in boundTypes) {
      final used = await (_db.select(_db.events)
            ..where((t) => t.eventTypeId.equals(type.id) & t.deletedAt.isNull())
            ..limit(1))
          .get();
      if (used.isNotEmpty) {
        throw StateError('仍有事件使用该物种的「${type.name}」类型，无法删除');
      }
    }

    await _db.transaction(() async {
      for (final type in boundTypes) {
        await (_db.delete(_db.eventTypes)..where((t) => t.id.equals(type.id)))
            .go();
      }
      await (_db.delete(_db.species)..where((t) => t.id.equals(id))).go();
    });
    await PetAvatarStorage.deleteIfExists(row.defaultAvatarPath);
  }
}
