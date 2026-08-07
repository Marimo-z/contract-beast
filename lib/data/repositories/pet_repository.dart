import 'package:drift/drift.dart';

import '../../core/dicts/app_dicts.dart';
import '../../services/pet_avatar_storage.dart';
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
    String? avatarPath,
    String? avatarIconId,
    String? avatarBgId,
    String? personality,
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
            avatarPath: Value(avatarPath),
            avatarIconId: Value(avatarIconId),
            avatarBgId: Value(avatarBgId),
            personality: Value(personality),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<bool> save(Pet pet) {
    return _db.update(_db.pets).replace(pet.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> setAvatarPath(int id, String? avatarPath) async {
    await (_db.update(_db.pets)..where((t) => t.id.equals(id))).write(
      PetsCompanion(
        avatarPath: Value(avatarPath),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setStatus(int id, String status) async {
    await (_db.update(_db.pets)..where((t) => t.id.equals(id))).write(
      PetsCompanion(
        status: Value(status),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archive(int id) => setStatus(id, PetStatusDict.archived);

  Future<void> markDead(int id) => setStatus(id, PetStatusDict.dead);

  /// 硬删除宠物及其事件、待办、账本、相册与头像文件（不可恢复）
  Future<void> delete(int id) async {
    final pet = await getById(id);
    final album = await (_db.select(_db.petAlbumPhotos)
          ..where((t) => t.petId.equals(id)))
        .get();
    await _db.transaction(() async {
      await (_db.delete(_db.petAlbumPhotos)..where((t) => t.petId.equals(id)))
          .go();
      await (_db.delete(_db.expenses)..where((t) => t.petId.equals(id))).go();
      await (_db.delete(_db.reminders)..where((t) => t.petId.equals(id))).go();
      await (_db.delete(_db.events)..where((t) => t.petId.equals(id))).go();
      await (_db.delete(_db.pets)..where((t) => t.id.equals(id))).go();
    });
    await PetAvatarStorage.deleteIfExists(pet?.avatarPath);
    for (final photo in album) {
      await PetAvatarStorage.deleteIfExists(photo.path);
    }
  }

  /// 记事件后累计好感（上限 100）
  Future<void> addAffinity(int petId, int gain) async {
    if (gain <= 0) return;
    final pet = await getById(petId);
    if (pet == null) return;
    final next = (pet.affinity + gain).clamp(0, AffinityGainDict.maxAffinity);
    if (next == pet.affinity) return;
    await (_db.update(_db.pets)..where((t) => t.id.equals(petId))).write(
      PetsCompanion(
        affinity: Value(next),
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
