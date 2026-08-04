import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/object_class_stamp.dart';
import '../../shared/widgets/section_block.dart';

final eventDetailProvider =
    StreamProvider.family<EventWithMeta?, int>((ref, id) async* {
  final repo = ref.watch(eventRepositoryProvider);
  await for (final list in repo.watchTimeline()) {
    EventWithMeta? found;
    for (final item in list) {
      if (item.event.id == id) {
        found = item;
        break;
      }
    }
    yield found;
  }
});

class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({super.key, required this.eventId});

  final int eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final async = ref.watch(eventDetailProvider(eventId));

    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (item) {
        if (item == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('事件不存在')),
            body: const Center(child: Text('未找到或已删除')),
          );
        }

        return Scaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              FileHeaderBar(
                itemCode: 'INC-${item.event.id.toString().padLeft(4, '0')}',
                title: item.eventType.name,
                subtitle: item.pet.name,
                stamp: ObjectClassStamp(
                  label: item.eventType.name,
                  tone: StampTone.seal,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionBlock(
                      title: '摘要',
                      englishTitle: 'Summary',
                      child: Text(
                        item.event.summary,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    SectionBlock(
                      title: '发生时间',
                      englishTitle: 'Occurred At',
                      child: Text(
                        DateFormat('yyyy-MM-dd HH:mm').format(item.event.occurredAt),
                        style: TextStyle(color: colors.textPrimary),
                      ),
                    ),
                    SectionBlock(
                      title: '备注',
                      englishTitle: 'Notes',
                      child: Text(
                        (item.event.note == null || item.event.note!.isEmpty)
                            ? '无'
                            : item.event.note!,
                        style: TextStyle(color: colors.textPrimary, height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.accentSeal,
                        side: BorderSide(color: colors.accentSeal),
                      ),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('删除事件'),
                            content: const Text('删除后可从备份恢复前的数据中找回。确认删除？'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('删除'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await ref
                              .read(eventRepositoryProvider)
                              .softDelete(eventId);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('已删除')),
                            );
                            context.pop();
                          }
                        }
                      },
                      child: const Text('删除此事件'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
