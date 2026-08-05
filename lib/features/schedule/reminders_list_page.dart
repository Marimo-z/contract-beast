import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';

final remindersListProvider = StreamProvider<List<ReminderWithMeta>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchAllWithMeta();
});

class RemindersListPage extends ConsumerWidget {
  const RemindersListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final async = ref.watch(remindersListProvider);

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'REMINDERS',
            title: '待办管理',
            subtitle: '循环提醒清单',
            stamp: HeaderOutlineButton(
              label: '新建待办',
              onPressed: () => context.push('/reminders/new'),
            ),
          ),
          Expanded(
            child: async.when(
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: '还没有循环待办。',
                      actionLabel: '新建待办',
                      onAction: () => context.push('/reminders/new'),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final r = item.reminder;
                    final mark = effectiveReminderDay(r);
                    final markText =
                        '${mark.month.toString().padLeft(2, '0')}-${mark.day.toString().padLeft(2, '0')}';
                    final snoozed = r.snoozeUntil != null &&
                        dateOnly(r.snoozeUntil!)
                            .isAfter(dateOnly(DateTime.now()));
                    return Material(
                      color: colors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: colors.borderRule),
                      ),
                      child: ListTile(
                        title: Text(
                          r.title?.trim().isNotEmpty == true
                              ? r.title!
                              : '${item.pet.name} · ${item.eventTypeName}',
                        ),
                        subtitle: Text(
                          '每 ${r.intervalDays} 天 · '
                          '${snoozed ? '延期至' : '下次'} $markText'
                          '${r.enabled ? '' : ' · 已关闭'}',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/reminders/${r.id}/edit'),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
            ),
          ),
        ],
      ),
    );
  }
}
