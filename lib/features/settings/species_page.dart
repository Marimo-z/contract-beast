import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';

final speciesListProvider = StreamProvider<List<SpeciesRow>>((ref) {
  return ref.watch(speciesRepositoryProvider).watchAll();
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

  Future<void> _rename(SpeciesRow row) async {
    final controller = TextEditingController(text: row.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名'),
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
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await ref.read(speciesRepositoryProvider).rename(row.id, name);
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _delete(SpeciesRow row) async {
    if (row.isSystem) {
      showAppSnack(context, '系统物种不可删除');
      return;
    }
    final ok = await showAppConfirm(
      context,
      title: '删除物种',
      message: '确认删除「${row.name}」？',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(speciesRepositoryProvider).delete(row.id);
      if (mounted) showAppSnack(context, '已删除');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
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
            itemCode: 'SPECIES',
            title: '物种管理',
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
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    return Material(
                      color: colors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: colors.borderRule),
                      ),
                      child: ListTile(
                        title: Text(row.name),
                        subtitle: Text(
                          row.isSystem ? '系统' : '自定义',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: '重命名',
                              onPressed: () => _rename(row),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            if (!row.isSystem)
                              IconButton(
                                tooltip: '删除',
                                onPressed: () => _delete(row),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colors.accentSeal,
                                ),
                              ),
                          ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('新增物种'),
      ),
    );
  }
}
