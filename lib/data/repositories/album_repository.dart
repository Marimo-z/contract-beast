import 'package:drift/drift.dart';

import '../../services/pet_album_storage.dart';
import '../../services/pet_avatar_storage.dart';
import '../db/app_database.dart';

class AlbumPhotoWithPet {
  AlbumPhotoWithPet({required this.photo, required this.pet});

  final PetAlbumPhoto photo;
  final Pet pet;
}

class AlbumRepository {
  AlbumRepository(this._db);

  final AppDatabase _db;

  Stream<List<AlbumPhotoWithPet>> watchAll() {
    final query = _db.select(_db.petAlbumPhotos).join([
      innerJoin(
        _db.pets,
        _db.pets.id.equalsExp(_db.petAlbumPhotos.petId),
      ),
    ])
      ..orderBy([OrderingTerm.desc(_db.petAlbumPhotos.createdAt)]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => AlbumPhotoWithPet(
              photo: row.readTable(_db.petAlbumPhotos),
              pet: row.readTable(_db.pets),
            ),
          )
          .toList();
    });
  }

  Stream<List<PetAlbumPhoto>> watchForPet(int petId) {
    return (_db.select(_db.petAlbumPhotos)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<List<PetAlbumPhoto>> listForPet(int petId) {
    return (_db.select(_db.petAlbumPhotos)
          ..where((t) => t.petId.equals(petId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<int> add({
    required int petId,
    required Uint8List sourceBytes,
    String? note,
  }) async {
    final path = await PetAlbumStorage.saveCompressed(
      petId: petId,
      sourceBytes: sourceBytes,
    );
    final count = await (_db.select(_db.petAlbumPhotos)
          ..where((t) => t.petId.equals(petId)))
        .get();
    return _db.into(_db.petAlbumPhotos).insert(
          PetAlbumPhotosCompanion.insert(
            petId: petId,
            path: path,
            note: Value(note),
            sortOrder: Value((count.length + 1) * 10),
            createdAt: DateTime.now(),
          ),
        );
  }

  Future<void> delete(int id) async {
    final row = await (_db.select(_db.petAlbumPhotos)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    await (_db.delete(_db.petAlbumPhotos)..where((t) => t.id.equals(id))).go();
    await PetAvatarStorage.deleteIfExists(row.path);
  }
}
