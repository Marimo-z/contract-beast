import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';
import '../../core/avatar/avatar_style.dart';
import '../../core/event_icons/event_icon_catalog.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../services/pet_avatar_storage.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/avatar_style_picker.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/event_icon_picker.dart';
import '../../shared/widgets/event_type_icon.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/section_block.dart';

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

  Future<void> _toggleHidden(SpeciesRow row) async {
    final hide = !row.isHidden;
    final ok = await showAppConfirm(
      context,
      title: hide ? '隐藏物种' : '显示物种',
      message: hide
          ? '隐藏后，「${row.name}」不会出现在建档下拉中，已有档案不受影响。'
          : '显示后，「${row.name}」会重新出现在建档下拉中。',
      confirmLabel: hide ? '隐藏' : '显示',
    );
    if (!ok) return;
    await ref.read(speciesRepositoryProvider).setHidden(row.id, hide);
    if (mounted) {
      showAppSnack(context, hide ? '已隐藏' : '已显示');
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
    final result = await _showTypeEditor(title: '新增事件类型');
    if (result == null) return;
    try {
      await ref.read(eventRepositoryProvider).createCustomType(
            name: result.name,
            speciesCode: widget.speciesCode,
            icon: result.icon,
          );
      if (mounted) showAppSnack(context, '已创建');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _editType(EventType type) async {
    final result = await _showTypeEditor(
      title: '编辑事件类型',
      initialName: type.name,
      initialIcon: EventIconCatalog.resolve(icon: type.icon, code: type.code),
    );
    if (result == null) return;
    try {
      await ref.read(eventRepositoryProvider).updateCustomType(
            id: type.id,
            name: result.name,
            icon: result.icon,
          );
      if (mounted) showAppSnack(context, '已保存');
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<({String name, String icon})?> _showTypeEditor({
    required String title,
    String initialName = '',
    String? initialIcon,
  }) async {
    final controller = TextEditingController(text: initialName);
    var iconId = initialIcon ?? EventIconCatalog.defaultIconId;
    return showDialog<({String name, String icon})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: '类型名称'),
                ),
                const SizedBox(height: 16),
                Text(
                  '图标',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.appColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                EventIconPicker(
                  selectedId: iconId,
                  onChanged: (id) => setLocal(() => iconId = id),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx, (name: name, icon: iconId));
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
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

  Future<void> _pickDefaultAvatar(SpeciesRow row) async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result == null || result.files.isEmpty) return;
    final platformFile = result.files.first;
    try {
      final bytes = await platformFile.xFile.readAsBytes();
      if (bytes.lengthInBytes > PetAvatarStorage.maxSourceBytes) {
        throw StateError('图片过大');
      }
      await PetAvatarStorage.deleteIfExists(row.defaultAvatarPath);
      final path = await PetAvatarStorage.saveSpeciesDefault(
        speciesCode: row.code,
        sourceBytes: bytes,
      );
      await ref
          .read(speciesRepositoryProvider)
          .setDefaultAvatarPath(row.id, path);
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  Future<void> _clearDefaultAvatar(SpeciesRow row) async {
    await PetAvatarStorage.deleteIfExists(row.defaultAvatarPath);
    await ref
        .read(speciesRepositoryProvider)
        .setDefaultAvatarPath(row.id, null);
  }

  Future<void> _setStyle(SpeciesRow row, {String? iconId, String? bgId}) async {
    await ref.read(speciesRepositoryProvider).setAvatarStyle(
          row.id,
          iconId: iconId ?? row.avatarIconId ?? AvatarCatalog.warningIconId,
          bgId: bgId ?? row.avatarBgId ?? AvatarCatalog.defaultBgId,
        );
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

        final types = typesAsync.valueOrNull ?? const <EventType>[];
        final typesLoading = typesAsync.isLoading && typesAsync.valueOrNull == null;
        final selectedIcon = species.avatarIconId ??
            (AvatarCatalog.hasIcon(species.code)
                ? species.code
                : AvatarCatalog.warningIconId);
        final selectedBg =
            species.avatarBgId ?? AvatarCatalog.defaultBgId;

        return Scaffold(
          body: Column(
            children: [
              FileHeaderBar(
                itemCode: species.code.toUpperCase(),
                title: species.name,
                subtitle: species.isSystem ? '预置物种' : '自定义物种',
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    // 1. 默认头像
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: SectionBlock(
                          title: '默认头像',
                          englishTitle: 'Default Avatar',
                          child: AvatarStylePicker(
                            preview: AvatarStyle(
                              speciesCode: species.code,
                              speciesPhotoPath: species.defaultAvatarPath,
                              speciesIconId: selectedIcon,
                              speciesBgId: selectedBg,
                            ),
                            selectedIconId: selectedIcon,
                            selectedBgId: selectedBg,
                            previewSize: 96,
                            actions: [
                              avatarActionButton(
                                label: '选择照片',
                                onPressed: () =>
                                    _pickDefaultAvatar(species),
                              ),
                              avatarActionButton(
                                label: '清除照片',
                                onPressed: species.defaultAvatarPath != null
                                    ? () => _clearDefaultAvatar(species)
                                    : null,
                              ),
                            ],
                            onIconChanged: (id) =>
                                _setStyle(species, iconId: id),
                            onBgChanged: (id) =>
                                _setStyle(species, bgId: id),
                          ),
                        ),
                      ),
                    ),
                    // 2. 自定义事件类型（随页面滚动，自然占高）
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: _SectionTitle(
                          title: '自定义事件',
                          englishTitle: 'Event Types',
                          trailing: OutlinedButton(
                            onPressed: _addType,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colors.accentClass,
                              side: BorderSide(color: colors.accentClass),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: const Text('新增事件'),
                          ),
                        ),
                      ),
                    ),
                    if (typesLoading)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      )
                    else if (types.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        sliver: SliverToBoxAdapter(
                          child: EmptyDossier(
                            message: '该物种暂无自定义事件类型。',
                            actionLabel: '新增类型',
                            onAction: _addType,
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        sliver: SliverReorderableList(
                          itemCount: types.length,
                          onReorderItem: (oldIndex, newIndex) async {
                            final list = [...types];
                            final item = list.removeAt(oldIndex);
                            list.insert(newIndex, item);
                            await ref
                                .read(eventRepositoryProvider)
                                .reorderCustomTypes(
                                  list.map((e) => e.id).toList(),
                                );
                          },
                          itemBuilder: (context, index) {
                            final type = types[index];
                            return Padding(
                              key: ValueKey(type.id),
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: colors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                  side: BorderSide(color: colors.borderRule),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  leading: ReorderableDragStartListener(
                                    index: index,
                                    child: Icon(
                                      Icons.drag_handle,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      EventTypeIcon(
                                        icon: type.icon,
                                        code: type.code,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(type.name)),
                                    ],
                                  ),
                                  trailing: Wrap(
                                    spacing: 4,
                                    children: [
                                      IconButton(
                                        onPressed: () => _editType(type),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        onPressed: () => _deleteType(type),
                                        icon: Icon(
                                          Icons.delete_outline,
                                          color: colors.accentSeal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    // 3. 物种操作放底部
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      sliver: SliverToBoxAdapter(
                        child: SectionBlock(
                          title: '物种管理',
                          englishTitle: 'Manage',
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _renameSpecies(species),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('重命名'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _toggleHidden(species),
                                      icon: Icon(
                                        species.isHidden
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        species.isHidden ? '显示' : '隐藏',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _deleteSpecies(species),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: colors.accentSeal,
                                  ),
                                  label: Text(
                                    '删除物种',
                                    style: TextStyle(
                                      color: colors.accentSeal,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.englishTitle,
    this.trailing,
  });

  final String title;
  final String? englishTitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (englishTitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        englishTitle!,
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 6),
          Container(height: 1, color: colors.borderRule),
        ],
      ),
    );
  }
}
