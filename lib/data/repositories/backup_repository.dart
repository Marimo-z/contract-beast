import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/app_database.dart';

class BackupResult {
  BackupResult({
    required this.pets,
    required this.eventTypes,
    required this.events,
    required this.settings,
    required this.species,
  });

  final int pets;
  final int eventTypes;
  final int events;
  final int settings;
  final int species;
}

class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const schemaVersion = 2;

  Future<Map<String, dynamic>> exportMap() async {
    final pets = await _db.select(_db.pets).get();
    final eventTypes = await _db.select(_db.eventTypes).get();
    final events = await _db.select(_db.events).get();
    final settings = await _db.select(_db.settings).get();
    final speciesRows = await _db.select(_db.species).get();

    return {
      'app': 'contract_beast',
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'species': speciesRows.map(_speciesToJson).toList(),
      'pets': pets.map(_petToJson).toList(),
      'eventTypes': eventTypes.map(_eventTypeToJson).toList(),
      'events': events.map(_eventToJson).toList(),
      'settings': settings.map(_settingToJson).toList(),
    };
  }

  Future<File> exportToFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(dir.path, 'contract_beast_backup_$stamp.json'));
    final json = const JsonEncoder.withIndent('  ').convert(await exportMap());
    await file.writeAsString(json, flush: true);
    return file;
  }

  Future<BackupResult> importFromJsonString(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式无效');
    }
    if (decoded['app'] != null && decoded['app'] != 'contract_beast') {
      throw const FormatException('不是契约兽备份文件');
    }

    final speciesRows = (decoded['species'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final pets = (decoded['pets'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final eventTypes = (decoded['eventTypes'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final events = (decoded['events'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final settings = (decoded['settings'] as List? ?? const [])
        .cast<Map<String, dynamic>>();

    await _db.transaction(() async {
      for (final row in speciesRows) {
        await _db.into(_db.species).insertOnConflictUpdate(
              SpeciesCompanion(
                id: Value(row['id'] as int),
                code: Value(row['code'] as String),
                name: Value(row['name'] as String),
                isSystem: Value(row['isSystem'] as bool? ?? false),
                sortOrder: Value(row['sortOrder'] as int? ?? 0),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }

      for (final row in eventTypes) {
        await _db.into(_db.eventTypes).insertOnConflictUpdate(
              EventTypesCompanion(
                id: Value(row['id'] as int),
                code: Value(row['code'] as String),
                name: Value(row['name'] as String),
                icon: Value(row['icon'] as String?),
                color: Value(row['color'] as String?),
                isSystem: Value(row['isSystem'] as bool? ?? false),
                speciesCode: Value(row['speciesCode'] as String?),
                schemaJson: Value(row['schemaJson'] as String? ?? '{}'),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }

      for (final row in pets) {
        await _db.into(_db.pets).insertOnConflictUpdate(
              PetsCompanion(
                id: Value(row['id'] as int),
                name: Value(row['name'] as String),
                species: Value(row['species'] as String? ?? ''),
                breed: Value(row['breed'] as String?),
                gender: Value(row['gender'] as String? ?? 'unknown'),
                birthday: Value(_parseDateOrNull(row['birthday'])),
                adoptedAt: Value(_parseDateOrNull(row['adoptedAt'])),
                avatarPath: Value(row['avatarPath'] as String?),
                note: Value(row['note'] as String?),
                status: Value(row['status'] as String? ?? 'active'),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }

      for (final row in events) {
        await _db.into(_db.events).insertOnConflictUpdate(
              EventsCompanion(
                id: Value(row['id'] as int),
                petId: Value(row['petId'] as int),
                eventTypeId: Value(row['eventTypeId'] as int),
                occurredAt: Value(_parseDate(row['occurredAt'])),
                summary: Value(row['summary'] as String? ?? ''),
                note: Value(row['note'] as String?),
                payloadJson: Value(row['payloadJson'] as String? ?? '{}'),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
                deletedAt: Value(_parseDateOrNull(row['deletedAt'])),
              ),
            );
      }

      for (final row in settings) {
        await _db.into(_db.settings).insertOnConflictUpdate(
              SettingsCompanion(
                key: Value(row['key'] as String),
                value: Value(row['value'] as String),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }
    });

    return BackupResult(
      pets: pets.length,
      eventTypes: eventTypes.length,
      events: events.length,
      settings: settings.length,
      species: speciesRows.length,
    );
  }

  Future<BackupResult> importFromFile(File file) {
    return file.readAsString().then(importFromJsonString);
  }

  Map<String, dynamic> _speciesToJson(SpeciesRow row) => {
        'id': row.id,
        'code': row.code,
        'name': row.name,
        'isSystem': row.isSystem,
        'sortOrder': row.sortOrder,
        'createdAt': row.createdAt.toIso8601String(),
        'updatedAt': row.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _petToJson(Pet pet) => {
        'id': pet.id,
        'name': pet.name,
        'species': pet.species,
        'breed': pet.breed,
        'gender': pet.gender,
        'birthday': pet.birthday?.toIso8601String(),
        'adoptedAt': pet.adoptedAt?.toIso8601String(),
        'avatarPath': pet.avatarPath,
        'note': pet.note,
        'status': pet.status,
        'createdAt': pet.createdAt.toIso8601String(),
        'updatedAt': pet.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _eventTypeToJson(EventType type) => {
        'id': type.id,
        'code': type.code,
        'name': type.name,
        'icon': type.icon,
        'color': type.color,
        'isSystem': type.isSystem,
        'speciesCode': type.speciesCode,
        'schemaJson': type.schemaJson,
        'createdAt': type.createdAt.toIso8601String(),
        'updatedAt': type.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _eventToJson(Event event) => {
        'id': event.id,
        'petId': event.petId,
        'eventTypeId': event.eventTypeId,
        'occurredAt': event.occurredAt.toIso8601String(),
        'summary': event.summary,
        'note': event.note,
        'payloadJson': event.payloadJson,
        'createdAt': event.createdAt.toIso8601String(),
        'updatedAt': event.updatedAt.toIso8601String(),
        'deletedAt': event.deletedAt?.toIso8601String(),
      };

  Map<String, dynamic> _settingToJson(Setting row) => {
        'key': row.key,
        'value': row.value,
        'updatedAt': row.updatedAt.toIso8601String(),
      };

  DateTime _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value);
    }
    return DateTime.now();
  }

  DateTime? _parseDateOrNull(Object? value) {
    if (value == null) return null;
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value);
    }
    return null;
  }
}
