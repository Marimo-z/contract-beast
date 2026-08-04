import 'package:drift/drift.dart';

import '../../core/dicts/app_dicts.dart';
import '../db/app_database.dart';

class PetRepository {
  PetRepository(this._db);

  final AppDatabase _db;

  Stream<List<Pet>> watchPets({bool includeArchived = false}) {
    final query = _db.select(_db.pets);
    if (!includeArchived) {
      query.where((t) => t.status.equals(PetStatusDict.active));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch();
  }

  Future<Pet?> getById(int id) {
    return (_db.select(_db.pets)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<Pet?> watchById(int id) {
    return (_db.select(_db.pets)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<int> create({
    required String name,
    String species = '',
    String? breed,
    String gender = 'unknown',
    DateTime? birthday,
    DateTime? adoptedAt,
    String? note,
  }) {
    final now = DateTime.now();
    return _db.into(_db.pets).insert(
          PetsCompanion.insert(
            name: name,
            species: Value(species),
            breed: Value(breed),
            gender: Value(gender),
            birthday: Value(birthday),
            adoptedAt: Value(adoptedAt),
            note: Value(note),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<bool> save(Pet pet) {
    return _db.update(_db.pets).replace(pet.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> archive(int id) async {
    await (_db.update(_db.pets)..where((t) => t.id.equals(id))).write(
      PetsCompanion(
        status: const Value(PetStatusDict.archived),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<Pet?> latestUsed() async {
    final event = await (_db.select(_db.events)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(1))
        .getSingleOrNull();
    if (event != null) {
      return getById(event.petId);
    }
    final pets = await (_db.select(_db.pets)
          ..where((t) => t.status.equals(PetStatusDict.active))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .get();
    return pets.isEmpty ? null : pets.first;
  }
}
