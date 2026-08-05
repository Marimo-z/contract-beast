import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../services/reminder_notification_service.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/timeline_entry.dart';

final _monthEventsProvider =
    StreamProvider.family<List<EventWithMeta>, ({int year, int month})>(
        (ref, key) {
  final from = DateTime(key.year, key.month, 1);
  final to = DateTime(key.year, key.month + 1, 0, 23, 59, 59);
  return ref.watch(eventRepositoryProvider).watchTimeline(from: from, to: to);
});

final _remindersMetaProvider = StreamProvider<List<ReminderWithMeta>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchAllWithMeta();
});

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key, this.initialDay});

  final DateTime? initialDay;

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialDay ?? DateTime.now();
    _selected = dateOnly(seed);
    _month = DateTime(_selected.year, _selected.month);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final svc = ref.read(reminderNotificationServiceProvider);
      await svc.requestPermission();
      await svc.resyncAll();
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      final last = DateTime(_month.year, _month.month + 1, 0).day;
      final day = _selected.day.clamp(1, last);
      _selected = DateTime(_month.year, _month.month, day);
    });
  }

  Future<void> _completeReminder(ReminderWithMeta item) async {
    final r = item.reminder;
    try {
      await ref.read(eventRepositoryProvider).create(
            petId: r.petId,
            eventTypeCode: r.eventTypeCode,
            occurredAt: DateTime.now(),
            summary: '待办完成 · ${item.eventTypeName}',
            payload: {'source': 'reminder', 'reminderId': r.id},
          );
      await ref.read(reminderRepositoryProvider).advanceAfterComplete(r.id);
      await ref.read(reminderNotificationServiceProvider).resyncAll();
      if (mounted) showAppSnack(context, '已完成并记入事件');
    } catch (e) {
      if (mounted) showAppSnack(context, '完成失败：$e');
    }
  }

  Future<void> _snooze(ReminderWithMeta item) async {
    try {
      await ref.read(reminderRepositoryProvider).snoozeOneDay(item.reminder.id);
      await ref.read(reminderNotificationServiceProvider).resyncAll();
      if (mounted) showAppSnack(context, '已延期至明天再提醒');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final eventsAsync = ref.watch(
      _monthEventsProvider((year: _month.year, month: _month.month)),
    );
    final remindersAsync = ref.watch(_remindersMetaProvider);
    final monthLabel = DateFormat('yyyy年M月', 'zh_CN').format(_month);

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'SITE-SCHEDULE',
            title: '日程',
            stamp: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => context.push('/reminders'),
                  child: Text(
                    '待办',
                    style: TextStyle(color: colors.textOnHeader),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/events/new'),
                  child: Text(
                    '记一笔',
                    style: TextStyle(color: colors.textOnHeader),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    monthLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: eventsAsync.when(
              data: (events) {
                final eventDays = <DateTime>{};
                for (final e in events) {
                  eventDays.add(dateOnly(e.event.occurredAt));
                }
                final reminderDays = <DateTime>{};
                final reminders = remindersAsync.valueOrNull ?? const [];
                final today = dateOnly(DateTime.now());
                for (final item in reminders) {
                  if (!item.reminder.enabled) continue;
                  final due = dateOnly(item.reminder.nextDueDate);
                  if (due.year == _month.year && due.month == _month.month) {
                    reminderDays.add(due);
                  }
                  if (!due.isAfter(today) &&
                      today.year == _month.year &&
                      today.month == _month.month) {
                    final sn = item.reminder.snoozeUntil;
                    if (sn == null || !dateOnly(sn).isAfter(today)) {
                      reminderDays.add(today);
                    }
                  }
                }
                return _MonthGrid(
                  month: _month,
                  selected: _selected,
                  eventDays: eventDays,
                  reminderDays: reminderDays,
                  onSelect: (d) => setState(() => _selected = d),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('$e'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                DateFormat('M月d日 EEEE', 'zh_CN').format(_selected),
                style: TextStyle(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: _DayPanel(
              day: _selected,
              eventsAsync: eventsAsync,
              remindersAsync: remindersAsync,
              onComplete: _completeReminder,
              onSnooze: _snooze,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/reminders/new'),
        icon: const Icon(Icons.alarm_add_outlined),
        label: const Text('新建待办'),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.eventDays,
    required this.reminderDays,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final Set<DateTime> eventDays;
  final Set<DateTime> reminderDays;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Monday=1 ... Sunday=7 → index 0=Mon
    final lead = (first.weekday + 6) % 7;
    final cells = lead + daysInMonth;
    final rows = ((cells + 6) ~/ 7);

    return Column(
      children: [
        Row(
          children: [
            for (final w in ['一', '二', '三', '四', '五', '六', '日'])
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: TextStyle(fontSize: 12, color: colors.textMuted),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++) ...[
                Builder(
                  builder: (context) {
                    final idx = r * 7 + c;
                    final dayNum = idx - lead + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 44));
                    }
                    final day = DateTime(month.year, month.month, dayNum);
                    final isSelected = dateOnly(selected) == day;
                    final hasEvent = eventDays.contains(day);
                    final hasReminder = reminderDays.contains(day);
                    return Expanded(
                      child: InkWell(
                        onTap: () => onSelect(day),
                        child: Container(
                          height: 44,
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.accentClass.withValues(alpha: 0.15)
                                : null,
                            border: Border.all(
                              color: isSelected
                                  ? colors.accentClass
                                  : colors.borderRule.withValues(alpha: 0.4),
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (hasEvent)
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: colors.accentClass,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  if (hasEvent && hasReminder)
                                    const SizedBox(width: 3),
                                  if (hasReminder)
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: colors.accentSeal,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _DayPanel extends StatelessWidget {
  const _DayPanel({
    required this.day,
    required this.eventsAsync,
    required this.remindersAsync,
    required this.onComplete,
    required this.onSnooze,
  });

  final DateTime day;
  final AsyncValue<List<EventWithMeta>> eventsAsync;
  final AsyncValue<List<ReminderWithMeta>> remindersAsync;
  final Future<void> Function(ReminderWithMeta) onComplete;
  final Future<void> Function(ReminderWithMeta) onSnooze;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final d = dateOnly(day);
    final today = dateOnly(DateTime.now());

    final dayEvents = (eventsAsync.valueOrNull ?? const [])
        .where((e) => dateOnly(e.event.occurredAt) == d)
        .toList();

    final dueReminders = (remindersAsync.valueOrNull ?? const []).where((item) {
      if (!item.reminder.enabled) return false;
      final due = dateOnly(item.reminder.nextDueDate);
      if (due.isAfter(d)) return false;
      // only show on the selected day if: selected is today and overdue/due, OR selected == due date
      if (d == today) {
        final sn = item.reminder.snoozeUntil;
        if (sn != null && dateOnly(sn).isAfter(today)) return false;
        return !due.isAfter(today);
      }
      return due == d;
    }).toList();

    if (dayEvents.isEmpty && dueReminders.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: EmptyDossier(
          message: '这一天暂无事件或待办。',
          actionLabel: '记一笔',
          onAction: () => context.push('/events/new'),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      children: [
        if (dueReminders.isNotEmpty) ...[
          Text(
            '待办',
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          for (final item in dueReminders) ...[
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
                side: BorderSide(color: colors.accentSeal.withValues(alpha: 0.5)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.reminder.title?.trim().isNotEmpty == true
                          ? item.reminder.title!
                          : '${item.pet.name} · ${item.eventTypeName}',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateOnly(item.reminder.nextDueDate).isBefore(today)
                          ? '已逾期 · 每 ${item.reminder.intervalDays} 天'
                          : '今日到期 · 每 ${item.reminder.intervalDays} 天',
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => onComplete(item),
                            child: const Text('完成'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => onSnooze(item),
                            child: const Text('延期一天'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
        ],
        if (dayEvents.isNotEmpty) ...[
          Text(
            '事件',
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          for (final item in dayEvents) ...[
            TimelineEntry(
              petName: item.pet.name,
              eventLabel: item.eventType.name,
              occurredAt: item.event.occurredAt,
              summary: item.event.summary,
              notePreview: item.event.note,
              onTap: () => context.push('/events/${item.event.id}'),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}
