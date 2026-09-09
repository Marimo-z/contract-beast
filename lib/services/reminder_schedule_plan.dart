import '../data/db/app_database.dart';
import '../data/repositories/reminder_repository.dart';

/// 待办系统通知的排程计划（纯逻辑，便于单测）。
class ReminderSchedulePlan {
  const ReminderSchedulePlan({
    required this.fireAt,
    required this.repeatDaily,
  });

  /// 下一次触发的本地墙钟时间（必须严格晚于排程时刻）。
  final DateTime fireAt;

  /// 是否按「每日同一时刻」重复，直到取消。
  /// 仅当有效提醒日 ≤ 今天（已到期/逾期）时为 true；
  /// 未来到期或延期到未来日用一次性，避免插件按 Time 匹配时提前到「今天」触发。
  final bool repeatDaily;
}

/// 计算下一次应触发的通知时间。
///
/// 规则：
/// 1. 在 [effectiveReminderDay] 的 remindHour:remindMinute 触发；
/// 2. 若该时刻已过，顺延到次日同一时刻（禁止用「现在+几分钟」，否则会频繁弹）；
/// 3. 已到期/逾期 → 每日重复；未到期 → 一次性。
ReminderSchedulePlan planReminderNotification(
  Reminder reminder, {
  DateTime? now,
}) {
  final clock = now ?? DateTime.now();
  final today = dateOnly(clock);
  final mark = effectiveReminderDay(reminder, clock);

  var fire = DateTime(
    mark.year,
    mark.month,
    mark.day,
    reminder.remindHour,
    reminder.remindMinute,
  );

  // 必须严格晚于现在，避免系统把「过去时间」当成立即触发。
  while (!fire.isAfter(clock)) {
    fire = fire.add(const Duration(days: 1));
  }

  final repeatDaily = !mark.isAfter(today);
  return ReminderSchedulePlan(fireAt: fire, repeatDaily: repeatDaily);
}
