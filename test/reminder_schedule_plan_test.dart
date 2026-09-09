import 'package:contract_beast/data/db/app_database.dart';
import 'package:contract_beast/data/repositories/reminder_repository.dart';
import 'package:contract_beast/services/reminder_schedule_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Reminder _reminder({
  required DateTime nextDueDate,
  int hour = 9,
  int minute = 0,
  DateTime? snoozeUntil,
}) {
  final now = DateTime(2026, 9, 9, 12);
  return Reminder(
    id: 1,
    petId: 1,
    eventTypeCode: 'feed',
    intervalDays: 1,
    nextDueDate: nextDueDate,
    remindHour: hour,
    remindMinute: minute,
    enabled: true,
    title: null,
    snoozeUntil: snoozeUntil,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test('未到期：在到期日设定时刻一次性提醒', () {
    final now = DateTime(2026, 9, 9, 10, 0);
    final plan = planReminderNotification(
      _reminder(nextDueDate: DateTime(2026, 9, 12), hour: 8, minute: 30),
      now: now,
    );
    expect(plan.fireAt, DateTime(2026, 9, 12, 8, 30));
    expect(plan.repeatDaily, isFalse);
  });

  test('今天到期且时刻未到：今天该时刻提醒，并按日重复', () {
    final now = DateTime(2026, 9, 9, 7, 0);
    final plan = planReminderNotification(
      _reminder(nextDueDate: DateTime(2026, 9, 9), hour: 9, minute: 0),
      now: now,
    );
    expect(plan.fireAt, DateTime(2026, 9, 9, 9, 0));
    expect(plan.repeatDaily, isTrue);
  });

  test('今天到期但时刻已过：顺延次日同一时刻，不立即弹', () {
    final now = DateTime(2026, 9, 9, 10, 0);
    final plan = planReminderNotification(
      _reminder(nextDueDate: DateTime(2026, 9, 9), hour: 9, minute: 0),
      now: now,
    );
    expect(plan.fireAt, DateTime(2026, 9, 10, 9, 0));
    expect(plan.repeatDaily, isTrue);
  });

  test('逾期多日：仍按今天/次日设定时刻，绝不 now+分钟', () {
    final now = DateTime(2026, 9, 9, 15, 30);
    final plan = planReminderNotification(
      _reminder(nextDueDate: DateTime(2026, 9, 1), hour: 9, minute: 0),
      now: now,
    );
    expect(plan.fireAt, DateTime(2026, 9, 10, 9, 0));
    expect(plan.repeatDaily, isTrue);
  });

  test('延期到未来日：在延期日设定时刻一次性提醒', () {
    final now = DateTime(2026, 9, 9, 12, 0);
    final plan = planReminderNotification(
      _reminder(
        nextDueDate: DateTime(2026, 9, 1),
        hour: 9,
        minute: 0,
        snoozeUntil: DateTime(2026, 9, 11),
      ),
      now: now,
    );
    expect(plan.fireAt, DateTime(2026, 9, 11, 9, 0));
    expect(plan.repeatDaily, isFalse);
  });
}
