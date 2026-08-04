import 'package:contract_beast/data/db/app_database.dart';
import 'package:contract_beast/data/repositories/backup_repository.dart';
import 'package:contract_beast/data/repositories/pet_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late BackupRepository backup;
  late PetRepository pets;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    backup = BackupRepository(db);
    pets = PetRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('export/import upserts pet data', () async {
    // Wait for onCreate seed
    await db.customSelect('SELECT 1').get();

    final id = await pets.create(name: '小青', species: 'snake');
    final exported = await backup.exportMap();
    expect(exported['app'], 'contract_beast');
    expect((exported['pets'] as List).length, 1);
    expect((exported['eventTypes'] as List).length, greaterThanOrEqualTo(6));

    await pets.create(name: '临时', species: 'cat');
    final result = await backup.importFromJsonString(
      // Re-import original snapshot — should upsert CB pet and keep structure
      // ignore: unnecessary_brace_in_string_interps
      '{"app":"contract_beast","version":1,"pets":[{"id":$id,"name":"小青改","species":"snake","breed":null,"gender":"unknown","birthday":null,"adoptedAt":null,"avatarPath":null,"note":null,"status":"active","createdAt":"2026-01-01T00:00:00.000","updatedAt":"2026-01-01T00:00:00.000"}],"eventTypes":[],"events":[],"settings":[]}',
    );

    expect(result.pets, 1);
    final pet = await pets.getById(id);
    expect(pet?.name, '小青改');
  });

  test('rejects non contract_beast backup', () async {
    await db.customSelect('SELECT 1').get();
    await expectLater(
      backup.importFromJsonString('{"app":"other","pets":[]}'),
      throwsA(isA<FormatException>()),
    );
  });
}
