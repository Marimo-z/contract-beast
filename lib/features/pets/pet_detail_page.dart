import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/utils/pet_age.dart';
import '../../core/utils/pet_code.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/object_class_stamp.dart';
import '../../shared/widgets/pet_avatar.dart';
import '../../shared/widgets/quick_record_row.dart';
import '../../shared/widgets/section_block.dart';
import '../../shared/widgets/timeline_entry.dart';
import '../settings/settings_page.dart';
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
    final datePattern =
        ref.watch(dateFormatProvider).valueOrNull ?? 'yyyy-MM-dd';
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };
    final speciesAvatarMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.defaultAvatarPath,
    };
    final speciesIconMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.avatarIconId,
    };
    final speciesBgMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.avatarBgId,
    };

    return petAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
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
        final status =
            findDict(PetStatusDict.items, pet.status)?.label ?? pet.status;
        final classLine = [
          species,
          if (pet.breed != null && pet.breed!.isNotEmpty) pet.breed!,
        ].join(' · ');
        final ageText = formatPetAge(pet.birthday) ?? '未登记';
        final adoptedText = pet.adoptedAt == null
            ? '未登记'
            : DateFormat('yyyy-MM-dd').format(pet.adoptedAt!);
        final genderCode = pet.gender;

        EventWithMeta? latestOf(String code, List<EventWithMeta> events) {
          for (final e in events) {
            if (e.eventType.code == code) return e;
          }
          return null;
        }

        String statusSummary(EventWithMeta item) {
          try {
            final map =
                jsonDecode(item.event.payloadJson) as Map<String, dynamic>;
            final rebuilt =
                EventRepository.buildSummary(item.eventType.code, map).trim();
            if (rebuilt.isNotEmpty) return rebuilt;
          } catch (_) {}
          final fallback = item.event.summary.trim();
          return fallback.isEmpty ? '有记录' : fallback;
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
                  tone: stampToneForPetStatus(pet.status),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PetAvatar(
                          path: pet.avatarPath,
                          speciesCode: pet.species,
                          speciesDefaultPath: speciesAvatarMap[pet.species],
                          iconId: pet.avatarIconId,
                          bgId: pet.avatarBgId,
                          speciesIconId: speciesIconMap[pet.species],
                          speciesBgId: speciesBgMap[pet.species],
                          size: 88,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 88,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        pet.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.libreBaskerville(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textPrimary,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                    _DetailGenderMark(genderCode: genderCode),
                                  ],
                                ),
                                Text(
                                  classLine,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                                _DetailMetaRow(
                                  label: '年龄',
                                  value: ageText,
                                  colors: colors,
                                ),
                                _DetailMetaRow(
                                  label: '收养',
                                  value: adoptedText,
                                  colors: colors,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SectionBlock(
                      title: '近期状态',
                      englishTitle: 'Recent Status',
                      child: typesAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('$e'),
                        data: (types) => eventsAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('$e'),
                          data: (events) {
                            if (types.isEmpty) {
                              return Text(
                                '暂无事件类型',
                                style: TextStyle(color: colors.textMuted),
                              );
                            }
                            return Column(
                              children: [
                                for (final t in types)
                                  _RecentStatusRow(
                                    label: t.name,
                                    item: latestOf(t.code, events),
                                    datePattern: datePattern,
                                    summaryOf: statusSummary,
                                  ),
                              ],
                            );
                          },
                        ),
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
                      trailing: TextButton(
                        onPressed: () => context.push(
                          '/home/timeline?petId=$petId',
                        ),
                        child: Text(
                          '全部',
                          style: TextStyle(color: colors.accentClass),
                        ),
                      ),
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
                    if (pet.note != null && pet.note!.trim().isNotEmpty)
                      SectionBlock(
                        title: '备注',
                        englishTitle: 'Notes',
                        child: Text(
                          pet.note!,
                          style: TextStyle(
                            color: colors.textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                context.push('/pets/$petId/edit'),
                            child: const Text('编辑'),
                          ),
                        ),
                        if (pet.status == PetStatusDict.active) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                final ok = await showAppConfirm(
                                  context,
                                  title: '归档档案',
                                  message:
                                      '归档后默认列表将隐藏该宠物，可在「查看归档」中找到。',
                                  confirmLabel: '确认归档',
                                );
                                if (!ok) return;
                                try {
                                  await ref
                                      .read(petRepositoryProvider)
                                      .archive(petId);
                                  if (context.mounted) {
                                    showAppSnack(context, '已归档');
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    showAppSnack(context, '归档失败：$e');
                                  }
                                }
                              },
                              child: const Text('归档'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.accentSeal,
                                side: BorderSide(color: colors.accentSeal),
                              ),
                              onPressed: () async {
                                final ok = await showAppConfirm(
                                  context,
                                  title: '标记死亡',
                                  message:
                                      '将状态改为「死亡」，默认列表不再显示。可在归档中查看。',
                                  confirmLabel: '确认',
                                );
                                if (!ok) return;
                                try {
                                  await ref
                                      .read(petRepositoryProvider)
                                      .markDead(petId);
                                  if (context.mounted) {
                                    showAppSnack(context, '已标记死亡');
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    showAppSnack(context, '操作失败：$e');
                                  }
                                }
                              },
                              child: const Text('死亡'),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.accentSeal,
                                side: BorderSide(color: colors.accentSeal),
                              ),
                              onPressed: () async {
                                final ok = await showAppConfirm(
                                  context,
                                  title: '删除档案',
                                  message:
                                      '将永久删除该宠物及其全部事件、待办，无法恢复。',
                                  confirmLabel: '确认删除',
                                );
                                if (!ok) return;
                                try {
                                  await ref
                                      .read(petRepositoryProvider)
                                      .delete(petId);
                                  if (context.mounted) {
                                    showAppSnack(context, '档案已删除');
                                    context.go('/pets');
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    showAppSnack(context, '删除失败：$e');
                                  }
                                }
                              },
                              child: const Text('删除'),
                            ),
                          ),
                        ],
                      ],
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

class _RecentStatusRow extends StatelessWidget {
  const _RecentStatusRow({
    required this.label,
    required this.item,
    required this.datePattern,
    required this.summaryOf,
  });

  final String label;
  final EventWithMeta? item;
  final String datePattern;
  final String Function(EventWithMeta item) summaryOf;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final empty = item == null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              empty ? '—' : summaryOf(item!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: empty ? colors.textMuted : colors.textPrimary,
                fontSize: 14,
                height: 1.3,
              ),
            ),
          ),
          if (!empty) ...[
            const SizedBox(width: 8),
            Text(
              DateFormat('$datePattern HH:mm').format(item!.event.occurredAt),
              style: GoogleFonts.ibmPlexMono(
                fontSize: 11,
                color: colors.textMuted,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailGenderMark extends StatelessWidget {
  const _DetailGenderMark({required this.genderCode});

  final String? genderCode;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final code = genderCode ?? 'unknown';
    final (IconData icon, Color color) = switch (code) {
      'male' => (Icons.male, const Color(0xFF3D6F8C)),
      'female' => (Icons.female, colors.accentSeal),
      _ => (Icons.question_mark, colors.textMuted),
    };
    return Icon(icon, size: 20, color: color);
  }
}

class _DetailMetaRow extends StatelessWidget {
  const _DetailMetaRow({
    required this.label,
    required this.value,
    required this.colors,
  });

  final String label;
  final String value;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label  ',
          style: TextStyle(fontSize: 12, color: colors.textMuted),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: colors.textPrimary,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}
