import 'package:drift/drift.dart';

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

  Future<List<SpeciesRow>> all() {
    return (_db.select(_db.species)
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
    return _db.into(_db.species).insert(
          SpeciesCompanion.insert(
            code: code,
            name: name.trim(),
            isSystem: const Value(false),
            sortOrder: const Value(1000),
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

  Future<void> delete(int id) async {
    final row = await (_db.select(_db.species)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    if (row.isSystem) throw StateError('系统物种不可删除');

    final usedPets = await (_db.select(_db.pets)
          ..where((t) => t.species.equals(row.code))
          ..limit(1))
        .get();
    if (usedPets.isNotEmpty) {
      throw StateError('仍有宠物使用该物种，无法删除');
    }

    final usedTypes = await (_db.select(_db.eventTypes)
          ..where((t) => t.speciesCode.equals(row.code))
          ..limit(1))
        .get();
    if (usedTypes.isNotEmpty) {
      throw StateError('仍有自定义事件类型绑定该物种，无法删除');
    }

    await (_db.delete(_db.species)..where((t) => t.id.equals(id))).go();
  }
}
