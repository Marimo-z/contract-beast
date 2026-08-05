import 'package:drift/drift.dart';

import '../db/app_database.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 日历红点 / 日详情 / 通知排程共用的「有效提醒日」：
/// - 已延期到未来 → 延期日
/// - 未到期 → 到期日
/// - 已逾期（未延期）→ 今天
DateTime effectiveReminderDay(Reminder r, [DateTime? now]) {
  final today = dateOnly(now ?? DateTime.now());
  final due = dateOnly(r.nextDueDate);
  final sn = r.snoozeUntil == null ? null : dateOnly(r.snoozeUntil!);
  if (sn != null && sn.isAfter(today)) return sn;
  if (due.isAfter(today)) return due;
  return today;
}


class ReminderWithMeta {
  ReminderWithMeta({
    required this.reminder,
    required this.pet,
    required this.eventTypeName,
  });

  final Reminder reminder;
  final Pet pet;
  final String eventTypeName;
}

class ReminderRepository {
  ReminderRepository(this._db);

  final AppDatabase _db;

  Stream<List<Reminder>> watchAll({bool enabledOnly = false}) {
    final q = _db.select(_db.reminders)
      ..orderBy([
        (t) => OrderingTerm.asc(t.nextDueDate),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (enabledOnly) {
      q.where((t) => t.enabled.equals(true));
    }
    return q.watch();
  }

  Stream<List<ReminderWithMeta>> watchAllWithMeta() {
    final query = _db.select(_db.reminders).join([
      innerJoin(_db.pets, _db.pets.id.equalsExp(_db.reminders.petId)),
      leftOuterJoin(
        _db.eventTypes,
        _db.eventTypes.code.equalsExp(_db.reminders.eventTypeCode),
      ),
    ])
      ..orderBy([OrderingTerm.asc(_db.reminders.nextDueDate)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        final reminder = row.readTable(_db.reminders);
        final pet = row.readTable(_db.pets);
        final type = row.readTableOrNull(_db.eventTypes);
        return ReminderWithMeta(
          reminder: reminder,
          pet: pet,
          eventTypeName: type?.name ?? reminder.eventTypeCode,
        );
      }).toList();
    });
  }

  Future<Reminder?> getById(int id) {
    return (_db.select(_db.reminders)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<Reminder>> allEnabled() {
    return (_db.select(_db.reminders)..where((t) => t.enabled.equals(true)))
        .get();
  }

  /// 某日应展示的待办：已启用，且 nextDueDate <= day，且未被 snooze 到 day 之后
  Future<List<ReminderWithMeta>> dueOnOrBefore(DateTime day) async {
    final d = dateOnly(day);
    final all = await (_db.select(_db.reminders)
          ..where((t) => t.enabled.equals(true)))
        .get();
    final result = <ReminderWithMeta>[];
    for (final r in all) {
      final due = dateOnly(r.nextDueDate);
      if (due.isAfter(d)) continue;
      if (r.snoozeUntil != null && dateOnly(r.snoozeUntil!).isAfter(d)) {
        continue;
      }
      final pet = await (_db.select(_db.pets)..where((t) => t.id.equals(r.petId)))
          .getSingleOrNull();
      if (pet == null) continue;
      final type = await (_db.select(_db.eventTypes)
            ..where((t) => t.code.equals(r.eventTypeCode)))
          .getSingleOrNull();
      result.add(
        ReminderWithMeta(
          reminder: r,
          pet: pet,
          eventTypeName: type?.name ?? r.eventTypeCode,
        ),
      );
    }
    result.sort((a, b) => a.reminder.nextDueDate.compareTo(b.reminder.nextDueDate));
    return result;
  }

  Future<int> create({
    required int petId,
    required String eventTypeCode,
    required int intervalDays,
    required DateTime nextDueDate,
    int remindHour = 9,
    int remindMinute = 0,
    String? title,
    bool enabled = true,
  }) async {
    final now = DateTime.now();
    return _db.into(_db.reminders).insert(
          RemindersCompanion.insert(
            petId: petId,
            eventTypeCode: eventTypeCode,
            intervalDays: intervalDays < 0 ? 0 : intervalDays,
            nextDueDate: dateOnly(nextDueDate),
            remindHour: Value(remindHour),
            remindMinute: Value(remindMinute),
            enabled: Value(enabled),
            title: Value(title),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> update(Reminder row) async {
    await (_db.update(_db.reminders)..where((t) => t.id.equals(row.id))).write(
      RemindersCompanion(
        petId: Value(row.petId),
        eventTypeCode: Value(row.eventTypeCode),
        intervalDays: Value(row.intervalDays < 0 ? 0 : row.intervalDays),
        nextDueDate: Value(dateOnly(row.nextDueDate)),
        remindHour: Value(row.remindHour),
        remindMinute: Value(row.remindMinute),
        enabled: Value(row.enabled),
        title: Value(row.title),
        snoozeUntil: Value(row.snoozeUntil),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.reminders)..where((t) => t.id.equals(id))).go();
  }

  /// 完成：推进 nextDue，清 snooze（不写事件，由上层写）
  /// intervalDays == 0 视为一次性，完成后关闭提醒
  Future<void> advanceAfterComplete(int id, {DateTime? fromDate}) async {
    final row = await getById(id);
    if (row == null) return;
    if (row.intervalDays < 1) {
      await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
        RemindersCompanion(
          enabled: const Value(false),
          snoozeUntil: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );
      return;
    }
    final base = dateOnly(fromDate ?? DateTime.now());
    final next = base.add(Duration(days: row.intervalDays));
    await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        nextDueDate: Value(next),
        snoozeUntil: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// 延期一天：仅 snooze 到明天
  Future<void> snoozeOneDay(int id) async {
    final tomorrow = dateOnly(DateTime.now()).add(const Duration(days: 1));
    await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        snoozeUntil: Value(tomorrow),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// 记事后匹配：同宠同类型且事件日落在 [nextDueDate, today]，推进且不写第二笔
  Future<List<int>> advanceMatchingEvent({
    required int petId,
    required String eventTypeCode,
    required DateTime occurredAt,
  }) async {
    final eventDay = dateOnly(occurredAt);
    final today = dateOnly(DateTime.now());
    final candidates = await (_db.select(_db.reminders)
          ..where(
            (t) =>
                t.enabled.equals(true) &
                t.petId.equals(petId) &
                t.eventTypeCode.equals(eventTypeCode),
          ))
        .get();

    final advanced = <int>[];
    for (final r in candidates) {
      final due = dateOnly(r.nextDueDate);
      if (eventDay.isBefore(due)) continue;
      if (due.isAfter(today)) continue;
      await advanceAfterComplete(r.id, fromDate: eventDay);
      advanced.add(r.id);
    }
    return advanced;
  }

  /// 某月内应显示红点的日期（按有效提醒日）
  Future<Set<DateTime>> reminderMarkDatesInMonth(DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    final all = await allEnabled();
    final marks = <DateTime>{};
    for (final r in all) {
      final mark = effectiveReminderDay(r);
      if (!mark.isBefore(start) && !mark.isAfter(end)) {
        marks.add(mark);
      }
    }
    return marks;
  }
}
