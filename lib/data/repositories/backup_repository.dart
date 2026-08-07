import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/event_icons/event_icon_catalog.dart';
import '../db/app_database.dart';

class BackupResult {
  BackupResult({
    required this.pets,
    required this.eventTypes,
    required this.events,
    required this.settings,
    required this.species,
    required this.reminders,
    required this.expenses,
    this.albumPhotos = 0,
  });

  final int pets;
  final int eventTypes;
  final int events;
  final int settings;
  final int species;
  final int reminders;
  final int expenses;
  final int albumPhotos;
}

class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  static const schemaVersion = 10;

  Future<Map<String, dynamic>> exportMap() async {
    final pets = await _db.select(_db.pets).get();
    final eventTypes = await _db.select(_db.eventTypes).get();
    final events = await _db.select(_db.events).get();
    final settings = await _db.select(_db.settings).get();
    final speciesRows = await _db.select(_db.species).get();
    final reminderRows = await _db.select(_db.reminders).get();
    final expenseRows = await _db.select(_db.expenses).get();
    final albumRows = await _db.select(_db.petAlbumPhotos).get();

    return {
      'app': 'contract_beast',
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'species': speciesRows.map(_speciesToJson).toList(),
      'pets': pets.map(_petToJson).toList(),
      'eventTypes': eventTypes.map(_eventTypeToJson).toList(),
      'events': events.map(_eventToJson).toList(),
      'reminders': reminderRows.map(_reminderToJson).toList(),
      'expenses': expenseRows.map(_expenseToJson).toList(),
      'albumPhotos': albumRows.map(_albumPhotoToJson).toList(),
      'settings': settings.map(_settingToJson).toList(),
    };
  }

  /// 导出为 zip：`data.json` + `media/**`（宠物头像与物种默认图）
  /// 写入临时目录，便于分享后由系统清理，避免污染档案目录。
  Future<File> exportToFile() async {
    final docs = await getApplicationDocumentsDirectory();
    final temp = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(temp.path, 'contract_beast_backup_$stamp.zip'));

    final json = const JsonEncoder.withIndent('  ').convert(await exportMap());
    final jsonBytes = utf8.encode(json);
    final archive = Archive();
    archive.addFile(ArchiveFile('data.json', jsonBytes.length, jsonBytes));

    final mediaRoot = Directory(p.join(docs.path, 'media'));
    if (await mediaRoot.exists()) {
      await for (final entity in mediaRoot.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        final name = p.basename(entity.path).toLowerCase();
        if (!name.endsWith('.jpg') &&
            !name.endsWith('.jpeg') &&
            !name.endsWith('.png')) {
          continue;
        }
        final rel = p
            .relative(entity.path, from: docs.path)
            .replaceAll('\\', '/');
        final bytes = await entity.readAsBytes();
        archive.addFile(ArchiveFile(rel, bytes.length, bytes));
      }
    }

    final zipBytes = ZipEncoder().encode(archive);
    await file.writeAsBytes(zipBytes, flush: true);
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
    final reminders = (decoded['reminders'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final expenses = (decoded['expenses'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final settings = (decoded['settings'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final albumPhotos = (decoded['albumPhotos'] as List? ?? const [])
        .cast<Map<String, dynamic>>();

    await _db.transaction(() async {
      // species.code / event_types.code 唯一：按 code 合并，避免 ON CONFLICT(id) 撞唯一键
      for (final row in speciesRows) {
        await _upsertSpeciesByCode(row);
      }

      final eventTypeIdMap = <int, int>{};
      for (final row in eventTypes) {
        final backupId = row['id'] as int;
        final localId = await _upsertEventTypeByCode(row);
        eventTypeIdMap[backupId] = localId;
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
                avatarIconId: Value(row['avatarIconId'] as String?),
                avatarBgId: Value(row['avatarBgId'] as String?),
                note: Value(row['note'] as String?),
                personality: Value(row['personality'] as String?),
                affinity: Value(row['affinity'] as int? ?? 0),
                status: Value(row['status'] as String? ?? 'active'),
                sortOrder: Value(row['sortOrder'] as int? ?? 0),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }

      for (final row in albumPhotos) {
        await _db.into(_db.petAlbumPhotos).insertOnConflictUpdate(
              PetAlbumPhotosCompanion(
                id: Value(row['id'] as int),
                petId: Value(row['petId'] as int),
                path: Value(row['path'] as String),
                note: Value(row['note'] as String?),
                sortOrder: Value(row['sortOrder'] as int? ?? 0),
                createdAt: Value(_parseDate(row['createdAt'])),
              ),
            );
      }

      for (final row in events) {
        final backupTypeId = row['eventTypeId'] as int;
        final localTypeId = eventTypeIdMap[backupTypeId] ?? backupTypeId;
        await _db.into(_db.events).insertOnConflictUpdate(
              EventsCompanion(
                id: Value(row['id'] as int),
                petId: Value(row['petId'] as int),
                eventTypeId: Value(localTypeId),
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

      for (final row in reminders) {
        await _db.into(_db.reminders).insertOnConflictUpdate(
              RemindersCompanion(
                id: Value(row['id'] as int),
                petId: Value(row['petId'] as int),
                eventTypeCode: Value(row['eventTypeCode'] as String),
                intervalDays: Value(row['intervalDays'] as int? ?? 1),
                nextDueDate: Value(_parseDate(row['nextDueDate'])),
                remindHour: Value(row['remindHour'] as int? ?? 9),
                remindMinute: Value(row['remindMinute'] as int? ?? 0),
                enabled: Value(row['enabled'] as bool? ?? true),
                title: Value(row['title'] as String?),
                snoozeUntil: Value(_parseDateOrNull(row['snoozeUntil'])),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
              ),
            );
      }

      for (final row in expenses) {
        await _db.into(_db.expenses).insertOnConflictUpdate(
              ExpensesCompanion(
                id: Value(row['id'] as int),
                petId: Value(row['petId'] as int),
                category: Value(row['category'] as String? ?? 'other'),
                amount: Value((row['amount'] as num?)?.toDouble() ?? 0),
                occurredAt: Value(_parseDate(row['occurredAt'])),
                note: Value(row['note'] as String?),
                createdAt: Value(_parseDate(row['createdAt'])),
                updatedAt: Value(_parseDate(row['updatedAt'])),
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
      reminders: reminders.length,
      expenses: expenses.length,
      albumPhotos: albumPhotos.length,
    );
  }

  /// 按唯一 code 合并物种；本地已有同 code 则更新（保留本地 id）
  Future<int> _upsertSpeciesByCode(Map<String, dynamic> row) async {
    final code = row['code'] as String;
    final name = row['name'] as String? ?? code;
    final isSystem = row['isSystem'] as bool? ?? false;
    final sortOrder = row['sortOrder'] as int? ?? 0;
    final isHidden = row['isHidden'] as bool? ?? false;
    final defaultAvatarPath = row['defaultAvatarPath'] as String?;
    final avatarIconId = row['avatarIconId'] as String?;
    final avatarBgId = row['avatarBgId'] as String?;
    final createdAt = _parseDate(row['createdAt']);
    final updatedAt = _parseDate(row['updatedAt']);
    final backupId = row['id'] as int;

    final byCode = await (_db.select(_db.species)
          ..where((t) => t.code.equals(code)))
        .getSingleOrNull();
    if (byCode != null) {
      await (_db.update(_db.species)..where((t) => t.id.equals(byCode.id)))
          .write(
        SpeciesCompanion(
          name: Value(name),
          isSystem: Value(isSystem),
          sortOrder: Value(sortOrder),
          isHidden: Value(isHidden),
          defaultAvatarPath: Value(defaultAvatarPath),
          avatarIconId: Value(avatarIconId),
          avatarBgId: Value(avatarBgId),
          updatedAt: Value(updatedAt),
        ),
      );
      return byCode.id;
    }

    final byId = await (_db.select(_db.species)
          ..where((t) => t.id.equals(backupId)))
        .getSingleOrNull();
    if (byId == null) {
      await _db.into(_db.species).insert(
            SpeciesCompanion.insert(
              id: Value(backupId),
              code: code,
              name: name,
              isSystem: Value(isSystem),
              sortOrder: Value(sortOrder),
              isHidden: Value(isHidden),
              defaultAvatarPath: Value(defaultAvatarPath),
              avatarIconId: Value(avatarIconId),
              avatarBgId: Value(avatarBgId),
              createdAt: createdAt,
              updatedAt: updatedAt,
            ),
          );
      return backupId;
    }

    // 备份 id 已被其它 code 占用：新开一行
    return _db.into(_db.species).insert(
          SpeciesCompanion.insert(
            code: code,
            name: name,
            isSystem: Value(isSystem),
            sortOrder: Value(sortOrder),
            isHidden: Value(isHidden),
            defaultAvatarPath: Value(defaultAvatarPath),
            avatarIconId: Value(avatarIconId),
            avatarBgId: Value(avatarBgId),
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
        );
  }

  /// 按唯一 code 合并事件类型，返回本地 id（供事件外键重映射）
  Future<int> _upsertEventTypeByCode(Map<String, dynamic> row) async {
    final code = row['code'] as String;
    final name = row['name'] as String? ?? code;
    final icon = EventIconCatalog.resolve(
      icon: row['icon'] as String?,
      code: code,
    );
    final color = row['color'] as String?;
    final isSystem = row['isSystem'] as bool? ?? false;
    final speciesCode = row['speciesCode'] as String?;
    final sortOrder = row['sortOrder'] as int? ?? 0;
    final schemaJson = row['schemaJson'] as String? ?? '{}';
    final createdAt = _parseDate(row['createdAt']);
    final updatedAt = _parseDate(row['updatedAt']);
    final backupId = row['id'] as int;

    final byCode = await (_db.select(_db.eventTypes)
          ..where((t) => t.code.equals(code)))
        .getSingleOrNull();
    if (byCode != null) {
      await (_db.update(_db.eventTypes)..where((t) => t.id.equals(byCode.id)))
          .write(
        EventTypesCompanion(
          name: Value(name),
          icon: Value(icon),
          color: Value(color),
          isSystem: Value(isSystem),
          speciesCode: Value(speciesCode),
          sortOrder: Value(sortOrder),
          schemaJson: Value(schemaJson),
          updatedAt: Value(updatedAt),
        ),
      );
      return byCode.id;
    }

    final byId = await (_db.select(_db.eventTypes)
          ..where((t) => t.id.equals(backupId)))
        .getSingleOrNull();
    if (byId == null) {
      await _db.into(_db.eventTypes).insert(
            EventTypesCompanion.insert(
              id: Value(backupId),
              code: code,
              name: name,
              icon: Value(icon),
              color: Value(color),
              isSystem: Value(isSystem),
              speciesCode: Value(speciesCode),
              sortOrder: Value(sortOrder),
              schemaJson: Value(schemaJson),
              createdAt: createdAt,
              updatedAt: updatedAt,
            ),
          );
      return backupId;
    }

    return _db.into(_db.eventTypes).insert(
          EventTypesCompanion.insert(
            code: code,
            name: name,
            icon: Value(icon),
            color: Value(color),
            isSystem: Value(isSystem),
            speciesCode: Value(speciesCode),
            sortOrder: Value(sortOrder),
            schemaJson: Value(schemaJson),
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
        );
  }

  Future<BackupResult> importFromFile(File file) async {
    final lower = file.path.toLowerCase();
    if (!lower.endsWith('.zip')) {
      throw const FormatException('请选择契约兽备份包（.zip）');
    }
    return _importFromZipBytes(await file.readAsBytes());
  }

  Future<BackupResult> _importFromZipBytes(List<int> bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    ArchiveFile? dataFile;
    final media = <String, Uint8List>{};

    for (final entry in archive) {
      if (!entry.isFile) continue;
      final name = entry.name.replaceAll('\\', '/');
      final raw = entry.content;
      if (name == 'data.json' || name.endsWith('/data.json')) {
        dataFile = entry;
      } else if (name.startsWith('media/')) {
        media[name] = raw;
      }
    }

    if (dataFile == null) {
      throw const FormatException('备份包内缺少 data.json');
    }
    final result = await importFromJsonString(utf8.decode(dataFile.content));

    if (media.isNotEmpty) {
      final docs = await getApplicationDocumentsDirectory();
      for (final entry in media.entries) {
        final out = File(p.join(docs.path, entry.key));
        await out.parent.create(recursive: true);
        await out.writeAsBytes(entry.value, flush: true);
      }
    }
    return result;
  }

  Map<String, dynamic> _speciesToJson(SpeciesRow row) => {
        'id': row.id,
        'code': row.code,
        'name': row.name,
        'isSystem': row.isSystem,
        'sortOrder': row.sortOrder,
        'isHidden': row.isHidden,
        'defaultAvatarPath': row.defaultAvatarPath,
        'avatarIconId': row.avatarIconId,
        'avatarBgId': row.avatarBgId,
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
        'avatarIconId': pet.avatarIconId,
        'avatarBgId': pet.avatarBgId,
        'note': pet.note,
        'personality': pet.personality,
        'affinity': pet.affinity,
        'status': pet.status,
        'sortOrder': pet.sortOrder,
        'createdAt': pet.createdAt.toIso8601String(),
        'updatedAt': pet.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _albumPhotoToJson(PetAlbumPhoto row) => {
        'id': row.id,
        'petId': row.petId,
        'path': row.path,
        'note': row.note,
        'sortOrder': row.sortOrder,
        'createdAt': row.createdAt.toIso8601String(),
      };

  Map<String, dynamic> _eventTypeToJson(EventType type) => {
        'id': type.id,
        'code': type.code,
        'name': type.name,
        'icon': EventIconCatalog.resolve(icon: type.icon, code: type.code),
        'color': type.color,
        'isSystem': type.isSystem,
        'speciesCode': type.speciesCode,
        'sortOrder': type.sortOrder,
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

  Map<String, dynamic> _reminderToJson(Reminder row) => {
        'id': row.id,
        'petId': row.petId,
        'eventTypeCode': row.eventTypeCode,
        'intervalDays': row.intervalDays,
        'nextDueDate': row.nextDueDate.toIso8601String(),
        'remindHour': row.remindHour,
        'remindMinute': row.remindMinute,
        'enabled': row.enabled,
        'title': row.title,
        'snoozeUntil': row.snoozeUntil?.toIso8601String(),
        'createdAt': row.createdAt.toIso8601String(),
        'updatedAt': row.updatedAt.toIso8601String(),
      };

  Map<String, dynamic> _expenseToJson(Expense row) => {
        'id': row.id,
        'petId': row.petId,
        'category': row.category,
        'amount': row.amount,
        'occurredAt': row.occurredAt.toIso8601String(),
        'note': row.note,
        'createdAt': row.createdAt.toIso8601String(),
        'updatedAt': row.updatedAt.toIso8601String(),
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
