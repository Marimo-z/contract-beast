import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/pet_age.dart';
import '../../core/utils/pet_code.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/archive_card.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/quick_record_row.dart';
import '../../shared/widgets/section_block.dart';
import '../../shared/widgets/timeline_entry.dart';
import '../settings/species_page.dart';

final _homePetsProvider = StreamProvider<List<Pet>>((ref) {
  return ref.watch(petRepositoryProvider).watchPets();
});

final _homeEventsProvider = StreamProvider<List<EventWithMeta>>((ref) {
  return ref.watch(eventRepositoryProvider).watchTimeline();
});

final _commonTypesProvider = StreamProvider<List<EventType>>((ref) {
  return ref.watch(eventRepositoryProvider).watchCommonTypes();
});

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petsAsync = ref.watch(_homePetsProvider);
    final eventsAsync = ref.watch(_homeEventsProvider);
    final typesAsync = ref.watch(_commonTypesProvider);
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
    final today = DateFormat('yyyy-MM-dd EEEE', 'zh_CN').format(DateTime.now());
    final colors = context.appColors;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          FileHeaderBar(
            itemCode: 'SITE-HOME',
            title: '档案',
            subtitle: today,
            stamp: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: colors.textOnHeader.withValues(alpha: 0.4),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.asset(
                  'assets/branding/app_icon.png',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionBlock(
                  title: '收容对象',
                  englishTitle: 'Active Objects',
                  trailing: OutlinedButton.icon(
                    onPressed: () => context.go('/pets/new'),
                    icon: const Icon(Icons.note_add_outlined, size: 18),
                    label: const Text('建档'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.accentClass,
                      side: BorderSide(color: colors.accentClass),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: VisualDensity.standard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  child: petsAsync.when(
                    data: (pets) {
                      if (pets.isEmpty) {
                        return EmptyDossier(
                          message: '尚无档案。创建第一只宠物，开始记录。',
                          actionLabel: '创建第一只宠物',
                          onAction: () => context.go('/pets/new'),
                        );
                      }
                      return SizedBox(
                        height: ArchiveCard.homeHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: pets.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final pet = pets[index];
                            return ArchiveCard(
                              width: 260,
                              height: ArchiveCard.homeHeight,
                              code: formatPetCode(pet.id),
                              name: pet.name,
                              speciesLabel: speciesMap[pet.species] ??
                                  (pet.species.isEmpty
                                      ? '未分类'
                                      : pet.species),
                              breed: pet.breed,
                              genderCode: pet.gender,
                              ageLabel: _homeAgeLabel(pet),
                              avatarPath: pet.avatarPath,
                              speciesCode: pet.species,
                              speciesDefaultPath: speciesAvatarMap[pet.species],
                              iconId: pet.avatarIconId,
                              bgId: pet.avatarBgId,
                              speciesIconId: speciesIconMap[pet.species],
                              speciesBgId: speciesBgMap[pet.species],
                              onTap: () => context.go('/pets/${pet.id}'),
                            );
                          },
                        ),
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('$e'),
                  ),
                ),
                SectionBlock(
                  title: '快捷记录',
                  englishTitle: 'Quick Record',
                  child: typesAsync.when(
                    data: (types) => QuickRecordRow(
                      types: types,
                      onRecord: (code) =>
                          context.push('/events/new?type=$code'),
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('$e'),
                  ),
                ),
                SectionBlock(
                  title: '最近记录',
                  englishTitle: 'Recent Incidents',
                  trailing: TextButton(
                    onPressed: () => context.push('/home/timeline'),
                    child: Text(
                      '全部',
                      style: TextStyle(color: colors.accentClass),
                    ),
                  ),
                  child: eventsAsync.when(
                    data: (events) {
                      if (events.isEmpty) {
                        return EmptyDossier(
                          message: '暂无事件。用上方快捷按钮记下第一条。',
                          actionLabel: '记一笔',
                          onAction: () => context.push('/events/new'),
                        );
                      }
                      return Column(
                        children: [
                          for (final item in events.take(8)) ...[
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
                          if (events.length > 8)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () =>
                                    context.push('/home/timeline'),
                                child: const Text('查看全部时间线'),
                              ),
                            ),
                        ],
                      );
                    },
                    loading: () => const CircularProgressIndicator(),
                    error: (e, _) => Text('加载失败：$e'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _homeAgeLabel(Pet pet) {
  final age = formatPetAge(pet.birthday);
  if (age != null) return age;
  if (pet.adoptedAt != null) {
    final days =
        DateTime.now().difference(pet.adoptedAt!).inDays.clamp(0, 99999);
    return '收养已 $days 天';
  }
  return null;
}
