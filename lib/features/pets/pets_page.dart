import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dicts/app_dicts.dart';
import '../../core/utils/pet_age.dart';
import '../../core/utils/pet_code.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/archive_card.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../../shared/widgets/object_class_stamp.dart';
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
  /// null = 全部物种
  String? _speciesCode;

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(petsListProvider(_showArchived));
    // 下拉仅未隐藏；名称映射仍用全量，避免已隐藏物种的宠物显示 code
    final visibleSpecies =
        ref.watch(speciesVisibleProvider).valueOrNull ?? const <SpeciesRow>[];
    final speciesMap = {
      for (final s
          in ref.watch(speciesListProvider).valueOrNull ?? const <SpeciesRow>[])
        s.code: s.name,
    };
    final speciesAvatarMap = {
      for (final s
          in ref.watch(speciesListProvider).valueOrNull ?? const <SpeciesRow>[])
        s.code: s.defaultAvatarPath,
    };
    final speciesIconMap = {
      for (final s
          in ref.watch(speciesListProvider).valueOrNull ?? const <SpeciesRow>[])
        s.code: s.avatarIconId,
    };
    final speciesBgMap = {
      for (final s
          in ref.watch(speciesListProvider).valueOrNull ?? const <SpeciesRow>[])
        s.code: s.avatarBgId,
    };

    // 若当前选中的物种已被隐藏，回退到「全部」
    if (_speciesCode != null &&
        !visibleSpecies.any((s) => s.code == _speciesCode)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _speciesCode = null);
      });
    }

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'SITE-OBJECTS',
            title: '宠物',
            subtitle: _showArchived ? '含归档 / 死亡对象' : '仅显示存活对象',
            stamp: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeaderOutlineButton(
                  label: _showArchived ? '隐藏归档' : '查看归档',
                  onPressed: () =>
                      setState(() => _showArchived = !_showArchived),
                ),
                const SizedBox(width: 8),
                HeaderOutlineButton(
                  label: '新增',
                  onPressed: () => context.push('/pets/new'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: '搜索昵称',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey(
                      'species-$_speciesCode-${visibleSpecies.length}',
                    ),
                    initialValue: _speciesCode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: '物种',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('全部'),
                      ),
                      for (final s in visibleSpecies)
                        DropdownMenuItem<String?>(
                          value: s.code,
                          child: Text(
                            s.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _speciesCode = v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: petsAsync.when(
              data: (pets) {
                final filtered = pets.where((p) {
                  if (_speciesCode != null && p.species != _speciesCode) {
                    return false;
                  }
                  if (_query.isEmpty) return true;
                  final q = _query.toLowerCase();
                  return p.name.toLowerCase().contains(q) ||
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
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final pet = filtered[index];
                    final species = speciesMap[pet.species] ??
                        (pet.species.isEmpty ? '未分类' : pet.species);
                    final status =
                        findDict(PetStatusDict.items, pet.status)?.label ??
                            pet.status;
                    final age = formatPetAge(pet.birthday);
                    return ArchiveCard(
                      code: formatPetCode(pet.id),
                      name: pet.name,
                      speciesLabel: species,
                      statusLabel: status,
                      statusTone: stampToneForPetStatus(pet.status),
                      breed: pet.breed,
                      genderCode: pet.gender,
                      ageLabel: age,
                      avatarPath: pet.avatarPath,
                      speciesCode: pet.species,
                      speciesDefaultPath: speciesAvatarMap[pet.species],
                      iconId: pet.avatarIconId,
                      bgId: pet.avatarBgId,
                      speciesIconId: speciesIconMap[pet.species],
                      speciesBgId: speciesBgMap[pet.species],
                      facts: [
                        if (pet.adoptedAt != null)
                          ArchiveCardFact(
                            label: '收养',
                            value:
                                '${pet.adoptedAt!.year}-${pet.adoptedAt!.month.toString().padLeft(2, '0')}-${pet.adoptedAt!.day.toString().padLeft(2, '0')}',
                          ),
                      ],
                      summaryLines: [
                        if (pet.note != null && pet.note!.trim().isNotEmpty)
                          pet.note!.trim(),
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
    );
  }
}
