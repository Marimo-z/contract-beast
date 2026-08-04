import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/utils/pet_code.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/archive_card.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../settings/species_page.dart';

final petsListProvider =
    StreamProvider.family<List<Pet>, bool>((ref, includeArchived) {
  return ref.watch(petRepositoryProvider).watchPets(includeArchived: includeArchived);
});

class PetsPage extends ConsumerStatefulWidget {
  const PetsPage({super.key});

  @override
  ConsumerState<PetsPage> createState() => _PetsPageState();
}

class _PetsPageState extends ConsumerState<PetsPage> {
  bool _showArchived = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final petsAsync = ref.watch(petsListProvider(_showArchived));
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'SITE-OBJECTS',
            title: '宠物档案库',
            subtitle: _showArchived ? '含已归档对象' : '仅显示在养对象',
            stamp: TextButton(
              onPressed: () => setState(() => _showArchived = !_showArchived),
              child: Text(
                _showArchived ? '隐藏归档' : '查看归档',
                style: TextStyle(color: colors.textOnHeader),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: '搜索昵称 / 物种',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: petsAsync.when(
              data: (pets) {
                final filtered = pets.where((p) {
                  if (_query.isEmpty) return true;
                  final q = _query.toLowerCase();
                  final speciesName =
                      (speciesMap[p.species] ?? p.species).toLowerCase();
                  return p.name.toLowerCase().contains(q) ||
                      speciesName.contains(q) ||
                      p.species.toLowerCase().contains(q) ||
                      (p.breed?.toLowerCase().contains(q) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: pets.isEmpty
                          ? '档案库为空。建立第一份收容档案。'
                          : '没有匹配的档案。',
                      actionLabel: '新增宠物',
                      onAction: () => context.push('/pets/new'),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final pet = filtered[index];
                    final species = speciesMap[pet.species] ??
                        (pet.species.isEmpty ? '未分类' : pet.species);
                    final status =
                        findDict(PetStatusDict.items, pet.status)?.label ??
                            pet.status;
                    return ArchiveCard(
                      code: formatPetCode(pet.id),
                      name: pet.name,
                      speciesLabel: species,
                      statusLabel: status,
                      summaryLines: [
                        if (pet.breed != null && pet.breed!.isNotEmpty)
                          '品种：${pet.breed}',
                        if (pet.note != null && pet.note!.isNotEmpty) pet.note!,
                      ],
                      onTap: () => context.push('/pets/${pet.id}'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/pets/new'),
        icon: const Icon(Icons.add),
        label: const Text('新增宠物'),
      ),
    );
  }
}
