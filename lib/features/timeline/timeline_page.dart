import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../../shared/widgets/timeline_entry.dart';

typedef TimelineFilter = ({int? petId, String? typeCode});

final filteredTimelineProvider =
    StreamProvider.family<List<EventWithMeta>, TimelineFilter>((ref, filter) {
  return ref.watch(eventRepositoryProvider).watchTimeline(
        petId: filter.petId,
        eventTypeCode: filter.typeCode,
      );
});

final petsForFilterProvider = StreamProvider<List<Pet>>((ref) {
  return ref.watch(petRepositoryProvider).watchPets(includeArchived: true);
});

final eventTypesForFilterProvider = StreamProvider<List<EventType>>((ref) {
  return ref.watch(eventRepositoryProvider).watchTypes();
});

class TimelinePage extends ConsumerStatefulWidget {
  const TimelinePage({super.key, this.initialPetId});

  final int? initialPetId;

  @override
  ConsumerState<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends ConsumerState<TimelinePage> {
  late int? _petId = widget.initialPetId;
  String? _typeCode;

  @override
  Widget build(BuildContext context) {
    final filteredAsync = ref.watch(
      filteredTimelineProvider((petId: _petId, typeCode: _typeCode)),
    );

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'SITE-LOG',
            title: '事件时间线',
            subtitle: '全局事件日志',
            stamp: HeaderOutlineButton(
              label: '记一笔',
              onPressed: () => context.push('/events/new'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _FilterBar(
              petId: _petId,
              typeCode: _typeCode,
              onPetChanged: (v) => setState(() => _petId = v),
              onTypeChanged: (v) => setState(() => _typeCode = v),
            ),
          ),
          Expanded(
            child: filteredAsync.when(
              data: (list) {
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: '时间线为空。记录第一条事件。',
                      actionLabel: '记一笔',
                      onAction: () => context.push('/events/new'),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return TimelineEntry(
                      petName: item.pet.name,
                      eventLabel: item.eventType.name,
                      occurredAt: item.event.occurredAt,
                      summary: item.event.summary,
                      notePreview: item.event.note,
                      onTap: () => context.push('/events/${item.event.id}'),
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

class _FilterBar extends ConsumerWidget {
  const _FilterBar({
    required this.petId,
    required this.typeCode,
    required this.onPetChanged,
    required this.onTypeChanged,
  });

  final int? petId;
  final String? typeCode;
  final ValueChanged<int?> onPetChanged;
  final ValueChanged<String?> onTypeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petsAsync = ref.watch(petsForFilterProvider);
    final typesAsync = ref.watch(eventTypesForFilterProvider);
    return Row(
      children: [
        Expanded(
          child: petsAsync.when(
            data: (pets) => DropdownButtonFormField<int?>(
              key: ValueKey('pet-$petId'),
              initialValue: petId,
              decoration: const InputDecoration(labelText: '宠物'),
              items: [
                const DropdownMenuItem(value: null, child: Text('全部')),
                for (final p in pets)
                  DropdownMenuItem(value: p.id, child: Text(p.name)),
              ],
              onChanged: onPetChanged,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: typesAsync.when(
            data: (types) => DropdownButtonFormField<String?>(
              key: ValueKey('type-$typeCode-${types.length}'),
              initialValue: typeCode,
              decoration: const InputDecoration(labelText: '类型'),
              items: [
                const DropdownMenuItem(value: null, child: Text('全部')),
                for (final item in types)
                  DropdownMenuItem(value: item.code, child: Text(item.name)),
              ],
              onChanged: onTypeChanged,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
