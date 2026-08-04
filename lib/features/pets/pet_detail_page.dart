import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/utils/pet_code.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/object_class_stamp.dart';
import '../../shared/widgets/quick_record_row.dart';
import '../../shared/widgets/section_block.dart';
import '../../shared/widgets/timeline_entry.dart';
import '../settings/species_page.dart';

final petDetailProvider = StreamProvider.family<Pet?, int>((ref, id) {
  return ref.watch(petRepositoryProvider).watchById(id);
});

final petEventsProvider =
    StreamProvider.family<List<EventWithMeta>, int>((ref, petId) {
  return ref.watch(eventRepositoryProvider).watchTimeline(petId: petId);
});

final petSpeciesTypesProvider =
    StreamProvider.family<List<EventType>, String>((ref, speciesCode) {
  if (speciesCode.isEmpty) {
    return ref.watch(eventRepositoryProvider).watchCommonTypes();
  }
  return ref.watch(eventRepositoryProvider).watchTypesForSpecies(speciesCode);
});

class PetDetailPage extends ConsumerWidget {
  const PetDetailPage({super.key, required this.petId});

  final int petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final petAsync = ref.watch(petDetailProvider(petId));
    final eventsAsync = ref.watch(petEventsProvider(petId));
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    return petAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (pet) {
        if (pet == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('档案不存在')),
            body: const Center(child: Text('未找到该对象')),
          );
        }

        final species = speciesMap[pet.species] ??
            (pet.species.isEmpty ? '未分类' : pet.species);
        final gender =
            findDict(GenderDict.items, pet.gender)?.label ?? pet.gender;
        final status =
            findDict(PetStatusDict.items, pet.status)?.label ?? pet.status;
        final classLine = [
          species,
          if (pet.breed != null && pet.breed!.isNotEmpty) pet.breed!,
          gender,
        ].join(' · ');

        String? latestOf(String code, List<EventWithMeta> events) {
          for (final e in events) {
            if (e.eventType.code == code) return e.event.summary;
          }
          return null;
        }

        final typesAsync = ref.watch(petSpeciesTypesProvider(pet.species));

        return Scaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              FileHeaderBar(
                itemCode: formatPetCode(pet.id),
                title: pet.name,
                subtitle: classLine,
                stamp: ObjectClassStamp(
                  label: status,
                  tone: pet.status == PetStatusDict.archived
                      ? StampTone.archived
                      : StampTone.safe,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => context.push('/pets/$petId/edit'),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('编辑档案'),
                      ),
                    ),
                    SectionBlock(
                      title: '近期状态',
                      englishTitle: 'Recent Status',
                      child: eventsAsync.when(
                        data: (events) {
                          final rows = [
                            ('最近喂食', latestOf(EventTypeDict.feed, events)),
                            ('最近体重', latestOf(EventTypeDict.weight, events)),
                            ('最近护理', latestOf(EventTypeDict.care, events)),
                            ('最近医疗', latestOf(EventTypeDict.medical, events)),
                          ];
                          return Column(
                            children: [
                              for (final row in rows)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 72,
                                        child: Text(
                                          row.$1,
                                          style: TextStyle(
                                            color: colors.textMuted,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          row.$2 ?? '—',
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('$e'),
                      ),
                    ),
                    SectionBlock(
                      title: '快捷记录',
                      englishTitle: 'Quick Record',
                      child: typesAsync.when(
                        data: (types) => QuickRecordRow(
                          types: types,
                          onRecord: (code) => context.push(
                            '/events/new?type=$code&petId=$petId',
                          ),
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('$e'),
                      ),
                    ),
                    SectionBlock(
                      title: '事件日志',
                      englishTitle: 'Incident Log',
                      child: eventsAsync.when(
                        data: (events) {
                          if (events.isEmpty) {
                            return EmptyDossier(
                              message: '该对象尚无事件。记录第一条。',
                              actionLabel: '记一笔',
                              onAction: () => context.push(
                                '/events/new?petId=$petId',
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final item in events) ...[
                                TimelineEntry(
                                  petName: item.pet.name,
                                  eventLabel: item.eventType.name,
                                  occurredAt: item.event.occurredAt,
                                  summary: item.event.summary,
                                  notePreview: item.event.note,
                                  onTap: () =>
                                      context.push('/events/${item.event.id}'),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          );
                        },
                        loading: () => const CircularProgressIndicator(),
                        error: (e, _) => Text('$e'),
                      ),
                    ),
                    SectionBlock(
                      title: '备注',
                      englishTitle: 'Notes',
                      child: Text(
                        (pet.note == null || pet.note!.isEmpty)
                            ? '无补充备注。'
                            : pet.note!,
                        style: TextStyle(
                          color: colors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    if (pet.status == PetStatusDict.active)
                      OutlinedButton(
                        onPressed: () async {
                          final ok = await showAppConfirm(
                            context,
                            title: '归档档案',
                            message: '归档后默认列表将隐藏该宠物，可稍后在归档中查看。',
                            confirmLabel: '确认归档',
                          );
                          if (!ok) return;
                          try {
                            await ref.read(petRepositoryProvider).archive(petId);
                            if (context.mounted) {
                              showAppSnack(context, '已归档');
                              context.go('/pets');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              showAppSnack(context, '归档失败：$e');
                            }
                          }
                        },
                        child: const Text('归档此对象'),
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
