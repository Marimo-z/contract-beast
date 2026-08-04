import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';

final speciesByCodeProvider =
    StreamProvider.family<SpeciesRow?, String>((ref, code) {
  return ref.watch(speciesRepositoryProvider).watchAll().map(
        (rows) => rows.where((r) => r.code == code).firstOrNull,
      );
});

final speciesCustomTypesProvider =
    StreamProvider.family<List<EventType>, String>((ref, speciesCode) {
  return ref
      .watch(eventRepositoryProvider)
      .watchCustomTypes(speciesCode: speciesCode);
});

class SpeciesDetailPage extends ConsumerStatefulWidget {
  const SpeciesDetailPage({super.key, required this.speciesCode});

  final String speciesCode;

  @override
  ConsumerState<SpeciesDetailPage> createState() => _SpeciesDetailPageState();
}

class _SpeciesDetailPageState extends ConsumerState<SpeciesDetailPage> {
  Future<void> _renameSpecies(SpeciesRow row) async {
    final controller = TextEditingController(text: row.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名物种'),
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

  Future<void> _deleteSpecies(SpeciesRow row) async {
    final ok = await showAppConfirm(
      context,
      title: '删除物种',
      message: '确认删除「${row.name}」？未使用的绑定事件类型会一并删除。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(speciesRepositoryProvider).delete(row.id);
      if (mounted) {
        showAppSnack(context, '已删除');
        context.pop();
      }
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _addType() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增事件类型'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: '类型名称'),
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
      await ref.read(eventRepositoryProvider).createCustomType(
            name: name,
            speciesCode: widget.speciesCode,
          );
      if (mounted) showAppSnack(context, '已创建');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _renameType(EventType type) async {
    final controller = TextEditingController(text: type.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: '类型名称'),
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
    await ref.read(eventRepositoryProvider).renameCustomType(type.id, name);
  }

  Future<void> _deleteType(EventType type) async {
    final ok = await showAppConfirm(
      context,
      title: '删除类型',
      message: '确认删除「${type.name}」？若仍有事件引用将无法删除。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(eventRepositoryProvider).deleteCustomType(type.id);
      if (mounted) showAppSnack(context, '已删除');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final speciesAsync = ref.watch(speciesByCodeProvider(widget.speciesCode));
    final typesAsync =
        ref.watch(speciesCustomTypesProvider(widget.speciesCode));

    return speciesAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (species) {
        if (species == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('物种不存在')),
            body: const Center(child: Text('未找到该物种')),
          );
        }

        return Scaffold(
          body: Column(
            children: [
              FileHeaderBar(
                itemCode: species.code.toUpperCase(),
                title: species.name,
                subtitle: species.isSystem ? '预置物种' : '自定义物种',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _renameSpecies(species),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('重命名'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _deleteSpecies(species),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: colors.accentSeal,
                        ),
                        label: Text(
                          '删除物种',
                          style: TextStyle(color: colors.accentSeal),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '自定义事件类型',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: typesAsync.when(
                  data: (types) {
                    if (types.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: EmptyDossier(
                          message: '该物种暂无自定义事件类型。',
                          actionLabel: '新增类型',
                          onAction: _addType,
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                      itemCount: types.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final type = types[index];
                        return Material(
                          color: colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                            side: BorderSide(color: colors.borderRule),
                          ),
                          child: ListTile(
                            title: Text(type.name),
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                IconButton(
                                  tooltip: '重命名',
                                  onPressed: () => _renameType(type),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: '删除',
                                  onPressed: () => _deleteType(type),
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
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('$e')),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addType,
            icon: const Icon(Icons.add),
            label: const Text('新增类型'),
          ),
        );
      },
    );
  }
}
