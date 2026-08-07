import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../db/app_database.dart';

class EventWithMeta {
  EventWithMeta({
    required this.event,
    required this.pet,
    required this.eventType,
  });

  final Event event;
  final Pet pet;
  final EventType eventType;
}

class EventRepository {
  EventRepository(this._db);

  final AppDatabase _db;

  Stream<List<EventWithMeta>> watchTimeline({
    int? petId,
    String? eventTypeCode,
    DateTime? from,
    DateTime? to,
  }) {
    final query = _db.select(_db.events).join([
      innerJoin(_db.pets, _db.pets.id.equalsExp(_db.events.petId)),
      innerJoin(
        _db.eventTypes,
        _db.eventTypes.id.equalsExp(_db.events.eventTypeId),
      ),
    ])
      ..where(_db.events.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(_db.events.occurredAt)]);

    if (petId != null) {
      query.where(_db.events.petId.equals(petId));
    }
    if (eventTypeCode != null) {
      query.where(_db.eventTypes.code.equals(eventTypeCode));
    }
    if (from != null) {
      query.where(_db.events.occurredAt.isBiggerOrEqualValue(from));
    }
    if (to != null) {
      query.where(_db.events.occurredAt.isSmallerOrEqualValue(to));
    }

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => EventWithMeta(
              event: row.readTable(_db.events),
              pet: row.readTable(_db.pets),
              eventType: row.readTable(_db.eventTypes),
            ),
          )
          .toList();
    });
  }

  Future<EventType?> typeByCode(String code) {
    return (_db.select(_db.eventTypes)..where((t) => t.code.equals(code)))
        .getSingleOrNull();
  }

  Future<List<EventType>> allTypes() {
    return (_db.select(_db.eventTypes)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Stream<List<EventType>> watchTypes() {
    return (_db.select(_db.eventTypes)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  /// 通用事件类型（系统 + speciesCode 为空）；排除已下线的「其他」
  Stream<List<EventType>> watchCommonTypes() {
    return (_db.select(_db.eventTypes)
          ..where(
            (t) =>
                t.isSystem.equals(true) &
                t.speciesCode.isNull() &
                t.code.isNotValue(EventTypeDict.other),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  /// 某物种可用：通用系统类型（不含「其他」）+ 绑定该物种的自定义类型
  Stream<List<EventType>> watchTypesForSpecies(String speciesCode) {
    return (_db.select(_db.eventTypes)
          ..where(
            (t) =>
                (t.isSystem.equals(true) &
                    t.speciesCode.isNull() &
                    t.code.isNotValue(EventTypeDict.other)) |
                (t.isSystem.equals(false) & t.speciesCode.equals(speciesCode)),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.isSystem),
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<List<EventType>> typesForSpecies(String speciesCode) {
    return (_db.select(_db.eventTypes)
          ..where(
            (t) =>
                (t.isSystem.equals(true) &
                    t.speciesCode.isNull() &
                    t.code.isNotValue(EventTypeDict.other)) |
                (t.isSystem.equals(false) & t.speciesCode.equals(speciesCode)),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.isSystem),
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Stream<List<EventType>> watchCustomTypes({String? speciesCode}) {
    final query = _db.select(_db.eventTypes)
      ..where((t) => t.isSystem.equals(false));
    if (speciesCode != null) {
      query.where((t) => t.speciesCode.equals(speciesCode));
    }
    query.orderBy([
      (t) => OrderingTerm.asc(t.sortOrder),
      (t) => OrderingTerm.asc(t.id),
    ]);
    return query.watch();
  }

  Future<int> createCustomType({
    required String name,
    required String speciesCode,
    String? icon,
  }) async {
    final now = DateTime.now();
    final code = 'custom_${now.millisecondsSinceEpoch}';
    final maxSort = await (_db.select(_db.eventTypes)
          ..where(
            (t) =>
                t.isSystem.equals(false) & t.speciesCode.equals(speciesCode),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.sortOrder)])
          ..limit(1))
        .getSingleOrNull();
    final sort = (maxSort?.sortOrder ?? 0) + 10;
    return _db.into(_db.eventTypes).insert(
          EventTypesCompanion.insert(
            code: code,
            name: name.trim(),
            icon: Value(icon ?? 'clipboard_pen'),
            color: const Value('stamp.archived'),
            isSystem: const Value(false),
            speciesCode: Value(speciesCode),
            sortOrder: Value(sort),
            schemaJson: const Value('{}'),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> renameCustomType(int id, String name) async {
    final row = await (_db.select(_db.eventTypes)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null || row.isSystem) {
      throw StateError('系统事件类型不可修改');
    }
    await (_db.update(_db.eventTypes)..where((t) => t.id.equals(id))).write(
      EventTypesCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateCustomType({
    required int id,
    String? name,
    String? icon,
  }) async {
    final row = await (_db.select(_db.eventTypes)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null || row.isSystem) {
      throw StateError('系统事件类型不可修改');
    }
    await (_db.update(_db.eventTypes)..where((t) => t.id.equals(id))).write(
      EventTypesCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        icon: icon == null ? const Value.absent() : Value(icon),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteCustomType(int id) async {
    final row = await (_db.select(_db.eventTypes)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null || row.isSystem) {
      throw StateError('系统事件类型不可删除');
    }
    final used = await (_db.select(_db.events)
          ..where((t) => t.eventTypeId.equals(id) & t.deletedAt.isNull())
          ..limit(1))
        .get();
    if (used.isNotEmpty) {
      throw StateError('仍有事件使用该类型，无法删除');
    }
    await (_db.delete(_db.eventTypes)..where((t) => t.id.equals(id))).go();
  }

  Future<void> reorderCustomTypes(List<int> orderedIds) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.eventTypes)
              ..where((t) => t.id.equals(orderedIds[i])))
            .write(
          EventTypesCompanion(
            sortOrder: Value((i + 1) * 10),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<Event?> getById(int id) {
    return (_db.select(_db.events)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// 某宠某类型最近一条未删除事件（用于表单默认填充）
  Future<Event?> latestForPetAndType({
    required int petId,
    required String eventTypeCode,
  }) async {
    final type = await typeByCode(eventTypeCode);
    if (type == null) return null;
    return (_db.select(_db.events)
          ..where(
            (t) =>
                t.petId.equals(petId) &
                t.eventTypeId.equals(type.id) &
                t.deletedAt.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> create({
    required int petId,
    required String eventTypeCode,
    required DateTime occurredAt,
    required String summary,
    String? note,
    Map<String, dynamic> payload = const {},
    bool applyAffinity = true,
  }) async {
    final type = await typeByCode(eventTypeCode);
    if (type == null) {
      throw StateError('未知事件类型: $eventTypeCode');
    }
    final now = DateTime.now();
    final id = await _db.into(_db.events).insert(
          EventsCompanion.insert(
            petId: petId,
            eventTypeId: type.id,
            occurredAt: occurredAt,
            summary: Value(summary),
            note: Value(note),
            payloadJson: Value(jsonEncode(payload)),
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (applyAffinity) {
      final enabled = await (_db.select(_db.settings)
            ..where((t) => t.key.equals(AppConstants.settingAffinityEnabled)))
          .getSingleOrNull();
      // 缺省开启
      if (enabled?.value != '0') {
        final gain = AffinityGainDict.gainFor(eventTypeCode);
        final pet = await (_db.select(_db.pets)
              ..where((t) => t.id.equals(petId)))
            .getSingleOrNull();
        if (pet != null) {
          final next =
              (pet.affinity + gain).clamp(0, AffinityGainDict.maxAffinity);
          if (next != pet.affinity) {
            await (_db.update(_db.pets)..where((t) => t.id.equals(petId)))
                .write(
              PetsCompanion(
                affinity: Value(next),
                updatedAt: Value(DateTime.now()),
              ),
            );
          }
        }
      }
    }
    return id;
  }

  Future<void> softDelete(int id) async {
    await (_db.update(_db.events)..where((t) => t.id.equals(id))).write(
      EventsCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  static String buildSummary(String typeCode, Map<String, dynamic> payload) {
    switch (typeCode) {
      case EventTypeDict.feed:
        final food = payload['food']?.toString().trim() ?? '';
        final amount = payload['amount']?.toString().trim() ?? '';
        final amountUnit = payload['unit']?.toString().trim() ?? '';
        final mass = payload['mass']?.toString().trim() ?? '';
        final massUnit = payload['massUnit']?.toString().trim() ?? 'g';
        final parts = <String>[];
        if (food.isNotEmpty) parts.add(food);
        if (amount.isNotEmpty) {
          // 数量为次数/份数；旧数据可能未存 unit
          final u = amountUnit.isEmpty ? '份' : amountUnit;
          parts.add('$amount$u');
        }
        if (mass.isNotEmpty) parts.add('$mass$massUnit');
        if (parts.isEmpty) return '喂食';
        return parts.join(' · ');
      case EventTypeDict.weight:
        final value = payload['value'];
        final unit = payload['unit']?.toString() ?? 'g';
        return value == null ? '体重记录' : '$value$unit';
      case EventTypeDict.care:
        return payload['item']?.toString() ?? '护理';
      case EventTypeDict.medical:
        return payload['medicine']?.toString() ?? '医疗';
      case EventTypeDict.observe:
        final mood = payload['mood']?.toString();
        return mood == null || mood.isEmpty ? '观察记录' : '精神：$mood';
      case EventTypeDict.breed:
        final title = payload['title']?.toString().trim() ?? '';
        return title.isEmpty ? '繁殖记录' : title;
      default:
        return payload['title']?.toString() ?? '自定义记录';
    }
  }
}
