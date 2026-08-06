import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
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

  test('import species merges by code when backup id differs', () async {
    await db.customSelect('SELECT 1').get();

    final local = await (db.select(db.species)
          ..where((t) => t.code.equals('snake')))
        .getSingle();
    // 备份用另一个 id 带同 code，旧逻辑会 UNIQUE(code) 失败
    final otherId = local.id + 1000;
    final now = DateTime.parse('2026-01-01T00:00:00.000');
    final payload = {
      'app': 'contract_beast',
      'version': 5,
      'species': [
        {
          'id': otherId,
          'code': 'snake',
          'name': '蛇·备份名',
          'isSystem': true,
          'sortOrder': 120,
          'isHidden': false,
          'createdAt': now.toIso8601String(),
          'updatedAt': now.toIso8601String(),
        },
      ],
      'pets': <Map<String, dynamic>>[],
      'eventTypes': <Map<String, dynamic>>[],
      'events': <Map<String, dynamic>>[],
      'reminders': <Map<String, dynamic>>[],
      'expenses': <Map<String, dynamic>>[],
      'settings': <Map<String, dynamic>>[],
    };

    await backup.importFromJsonString(jsonEncode(payload));

    final rows = await (db.select(db.species)
          ..where((t) => t.code.equals('snake')))
        .get();
    expect(rows.length, 1);
    expect(rows.single.id, local.id);
    expect(rows.single.name, '蛇·备份名');
  });

  test('importFromFile rejects non-zip', () async {
    await db.customSelect('SELECT 1').get();
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}cb_backup_reject.json',
    );
    await file.writeAsString('{"app":"contract_beast","pets":[]}');
    addTearDown(() async {
      if (await file.exists()) await file.delete();
    });
    await expectLater(
      backup.importFromFile(file),
      throwsA(isA<FormatException>()),
    );
  });

  test('importFromFile accepts zip with data.json', () async {
    await db.customSelect('SELECT 1').get();

    final id = await pets.create(name: 'zip宠', species: 'cat');
    final json = jsonEncode(await backup.exportMap());
    final jsonBytes = utf8.encode(json);
    final archive = Archive()
      ..addFile(ArchiveFile('data.json', jsonBytes.length, jsonBytes));
    final zipBytes = ZipEncoder().encode(archive);

    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}cb_backup_test.zip',
    );
    await file.writeAsBytes(zipBytes, flush: true);
    addTearDown(() async {
      if (await file.exists()) await file.delete();
    });

    await pets.create(name: '干扰', species: 'dog');
    final result = await backup.importFromFile(file);
    expect(result.pets, greaterThanOrEqualTo(1));
    final pet = await pets.getById(id);
    expect(pet?.name, 'zip宠');
  });
}
