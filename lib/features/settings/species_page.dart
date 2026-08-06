import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../../shared/widgets/pet_avatar.dart';

/// 物种管理（含隐藏）完整列表
final speciesListProvider = StreamProvider<List<SpeciesRow>>((ref) {
  return ref.watch(speciesRepositoryProvider).watchAll();
});

/// 建档下拉：仅未隐藏
final speciesVisibleProvider = StreamProvider<List<SpeciesRow>>((ref) {
  return ref.watch(speciesRepositoryProvider).watchVisible();
});

class SpeciesPage extends ConsumerStatefulWidget {
  const SpeciesPage({super.key});

  @override
  ConsumerState<SpeciesPage> createState() => _SpeciesPageState();
}

class _SpeciesPageState extends ConsumerState<SpeciesPage> {
  Future<void> _add() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增物种'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: '物种名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await ref.read(speciesRepositoryProvider).create(name: name);
      if (mounted) showAppSnack(context, '已创建');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _onReorder(List<SpeciesRow> rows, int oldIndex, int newIndex) async {
    final list = [...rows];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    await ref.read(speciesRepositoryProvider).reorder(list.map((e) => e.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final async = ref.watch(speciesListProvider);

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'SPECIES',
            title: '物种管理',
            subtitle: '长按拖动可调整顺序',
            stamp: HeaderOutlineButton(
              label: '新增',
              onPressed: _add,
            ),
          ),
          Expanded(
            child: async.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: '暂无物种。',
                      actionLabel: '新增物种',
                      onAction: _add,
                    ),
                  );
                }
                return ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: rows.length,
                  onReorderItem: (oldIndex, newIndex) =>
                      _onReorder(rows, oldIndex, newIndex),
                  // 透明代理，避免把 item 底部间距当成白底一起抬起
                  proxyDecorator: (child, index, animation) {
                    return AnimatedBuilder(
                      animation: animation,
                      builder: (context, child) {
                        final t = Curves.easeInOut.transform(animation.value);
                        return Material(
                          elevation: 4 * t,
                          color: Colors.transparent,
                          shadowColor: colors.header.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                          child: child,
                        );
                      },
                      child: child,
                    );
                  },
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    return Padding(
                      key: ValueKey(row.id),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: BorderSide(color: colors.borderRule),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: PetAvatar(
                            speciesCode: row.code,
                            speciesDefaultPath: row.defaultAvatarPath,
                            speciesIconId: row.avatarIconId,
                            speciesBgId: row.avatarBgId,
                            size: 40,
                          ),
                          title: Text(row.name),
                          subtitle: Text(
                            [
                              row.isSystem ? '预置' : '自定义',
                              if (row.isHidden) '已隐藏',
                            ].join(' · '),
                            style: TextStyle(
                              color: row.isHidden
                                  ? colors.accentSeal
                                  : colors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.push('/settings/species/${row.code}'),
                        ),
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
