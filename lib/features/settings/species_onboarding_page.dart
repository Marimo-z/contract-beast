import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/file_header_bar.dart';
import 'species_page.dart';

/// 首次进入：挑选常用物种，其余隐藏
class SpeciesOnboardingPage extends ConsumerStatefulWidget {
  const SpeciesOnboardingPage({super.key});

  @override
  ConsumerState<SpeciesOnboardingPage> createState() =>
      _SpeciesOnboardingPageState();
}

class _SpeciesOnboardingPageState extends ConsumerState<SpeciesOnboardingPage> {
  final _selected = <String>{};
  bool _saving = false;

  Future<void> _finish({required bool skip}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(speciesRepositoryProvider);
      if (!skip) {
        await repo.applyOnboardingSelection(_selected);
      }
      await ref.read(settingsRepositoryProvider).set(
            AppConstants.settingSpeciesOnboardingDone,
            '1',
          );
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final async = ref.watch(speciesListProvider);

    return Scaffold(
      body: Column(
        children: [
          const FileHeaderBar(
            itemCode: 'WELCOME',
            title: '选择你的物种',
            subtitle: '先挑几个常养的，其它可以以后再开',
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (rows) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Text(
                      '点选一个或多个喜欢的物种；未选中的会先隐藏，建档时不出现。',
                      style: TextStyle(
                        color: colors.textPrimary,
                        height: 1.45,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '以后可以到「我的 → 物种管理」随时改显示、排序或新增。',
                      style: TextStyle(
                        color: colors.textMuted,
                        height: 1.4,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final row in rows)
                          FilterChip(
                            label: Text(row.name),
                            selected: _selected.contains(row.code),
                            onSelected: (v) {
                              setState(() {
                                if (v) {
                                  _selected.add(row.code);
                                } else {
                                  _selected.remove(row.code);
                                }
                              });
                            },
                            selectedColor:
                                colors.accentClass.withValues(alpha: 0.2),
                            checkmarkColor: colors.accentClass,
                            side: BorderSide(
                              color: _selected.contains(row.code)
                                  ? colors.accentClass
                                  : colors.borderRule,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _selected.isEmpty
                          ? '尚未选择（可点下方跳过，先全部保留）'
                          : '已选 ${_selected.length} 个',
                      style: GoogleFonts.ibmPlexMono(
                        fontSize: 12,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving || _selected.isEmpty
                          ? null
                          : () => _finish(skip: false),
                      child: Text(_saving ? '保存中…' : '确认选择'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _saving ? null : () => _finish(skip: true),
                    child: const Text('跳过，以后再说'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
