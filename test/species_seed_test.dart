import 'package:contract_beast/core/dicts/app_dicts.dart';
import 'package:contract_beast/data/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds preset species and species-bound event types', () async {
    await db.customSelect('SELECT 1').get();

    final species = await db.select(db.species).get();
    expect(
      species.map((e) => e.code),
      containsAll([
        'cat',
        'dog',
        'snake',
        'hamster',
        'spider',
        'fish',
        'rabbit',
      ]),
    );

    final types = await db.select(db.eventTypes).get();
    final shed = types.where((t) => t.code == 'snake_shed').single;
    expect(shed.name, '蜕皮');
    expect(shed.speciesCode, 'snake');
    expect(shed.isSystem, isFalse);

    for (final seed in SpeciesEventTypeDict.items) {
      expect(types.any((t) => t.code == seed.code), isTrue);
    }
  });
}
