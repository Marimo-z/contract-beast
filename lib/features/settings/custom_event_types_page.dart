import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import 'species_page.dart';

final customEventTypesProvider = StreamProvider<List<EventType>>((ref) {
  return ref.watch(eventRepositoryProvider).watchCustomTypes();
});

class CustomEventTypesPage extends ConsumerStatefulWidget {
  const CustomEventTypesPage({super.key});

  @override
  ConsumerState<CustomEventTypesPage> createState() =>
      _CustomEventTypesPageState();
}

class _CustomEventTypesPageState extends ConsumerState<CustomEventTypesPage> {
  Future<void> _add() async {
    final species = await ref.read(speciesRepositoryProvider).all();
    if (!mounted) return;
    if (species.isEmpty) {
      showAppSnack(context, '请先在「物种管理」中添加物种');
      return;
    }

    final nameCtrl = TextEditingController();
    var speciesCode = species.first.code;

    final result = await showDialog<({String name, String speciesCode})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('新增自定义类型'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: speciesCode,
                decoration: const InputDecoration(labelText: '绑定物种'),
                items: [
                  for (final s in species)
                    DropdownMenuItem(value: s.code, child: Text(s.name)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setLocal(() => speciesCode = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: '类型名称'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx, (name: name, speciesCode: speciesCode));
              },
              child: const Text('创建'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    try {
      await ref.read(eventRepositoryProvider).createCustomType(
            name: result.name,
            speciesCode: result.speciesCode,
          );
      if (mounted) showAppSnack(context, '已创建');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _rename(EventType type) async {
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

  Future<void> _delete(EventType type) async {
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
    final async = ref.watch(customEventTypesProvider);
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    return Scaffold(
      body: Column(
        children: [
          const FileHeaderBar(
            itemCode: 'CUSTOM-TYPES',
            title: '自定义事件类型',
          ),
          Expanded(
            child: async.when(
              data: (types) {
                if (types.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: '还没有自定义事件类型。',
                      actionLabel: '新增类型',
                      onAction: _add,
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: types.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final type = types[index];
                    final speciesLabel =
                        speciesMap[type.speciesCode] ?? type.speciesCode ?? '—';
                    return Material(
                      color: colors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: colors.borderRule),
                      ),
                      child: ListTile(
                        title: Text(type.name),
                        subtitle: Text(
                          '物种：$speciesLabel',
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
                              onPressed: () => _rename(type),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: '删除',
                              onPressed: () => _delete(type),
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
        label: const Text('新增类型'),
      ),
    );
  }
}
