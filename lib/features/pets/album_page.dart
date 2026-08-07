import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/album_repository.dart';
import '../../data/repositories/providers.dart';
import '../../services/pet_avatar_storage.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../settings/species_page.dart';

enum _AlbumFilter { all, byPet, bySpecies }

final _albumAllProvider = StreamProvider<List<AlbumPhotoWithPet>>((ref) {
  return ref.watch(albumRepositoryProvider).watchAll();
});

final _petsForAlbumProvider = StreamProvider<List<Pet>>((ref) {
  return ref.watch(petRepositoryProvider).watchPets(includeArchived: true);
});

/// 宠物相册：全部 / 按宠物 / 按物种
class AlbumPage extends ConsumerStatefulWidget {
  const AlbumPage({super.key, this.initialPetId});

  final int? initialPetId;

  @override
  ConsumerState<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends ConsumerState<AlbumPage> {
  late _AlbumFilter _filter;
  int? _petId;
  String? _speciesCode;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _petId = widget.initialPetId;
    _filter = widget.initialPetId != null
        ? _AlbumFilter.byPet
        : _AlbumFilter.all;
  }

  Future<void> _addPhoto() async {
    final pets =
        ref.read(_petsForAlbumProvider).valueOrNull ?? const <Pet>[];
    if (pets.isEmpty) {
      showAppSnack(context, '请先建档后再添加相册');
      return;
    }
    var targetPetId = _petId;
    if (targetPetId == null) {
      targetPetId = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('选择宠物'),
          children: [
            for (final p in pets)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, p.id),
                child: Text(p.name),
              ),
          ],
        ),
      );
      if (targetPetId == null) return;
    }

    final picked = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (picked == null || picked.files.isEmpty) return;

    setState(() => _uploading = true);
    try {
      final repo = ref.read(albumRepositoryProvider);
      var ok = 0;
      for (final f in picked.files) {
        try {
          final bytes = await f.xFile.readAsBytes();
          await repo.add(petId: targetPetId, sourceBytes: bytes);
          ok++;
        } catch (_) {}
      }
      if (mounted) {
        showAppSnack(context, ok > 0 ? '已添加 $ok 张' : '未能添加照片');
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _openPhoto(AlbumPhotoWithPet item) async {
    final file = await PetAvatarStorage.resolveExisting(item.photo.path);
    if (!mounted) return;
    if (file == null) {
      showAppSnack(context, '找不到图片文件');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final colors = ctx.appColors;
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: InteractiveViewer(
                  child: Image.file(file, fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.pet.name,
                        style: TextStyle(color: colors.textPrimary),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final ok = await showAppConfirm(
                          context,
                          title: '删除照片',
                          message: '确定从相册中删除这张照片？',
                          confirmLabel: '删除',
                        );
                        if (!ok) return;
                        await ref
                            .read(albumRepositoryProvider)
                            .delete(item.photo.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        '删除',
                        style: TextStyle(color: colors.accentSeal),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('关闭'),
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

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final albumAsync = ref.watch(_albumAllProvider);
    final petsAsync = ref.watch(_petsForAlbumProvider);
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'ALBUM',
            title: '宠物相册',
            subtitle: '全部 · 按宠 · 按物种',
            stamp: HeaderOutlineButton(
              label: _uploading ? '…' : '添加',
              onPressed: _uploading ? () {} : _addPhoto,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                for (final (f, label) in [
                  (_AlbumFilter.all, '全部'),
                  (_AlbumFilter.byPet, '按宠物'),
                  (_AlbumFilter.bySpecies, '按物种'),
                ]) ...[
                  if (f != _AlbumFilter.all) const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _filter = f),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _filter == f
                            ? colors.accentClass
                            : colors.textPrimary,
                        side: BorderSide(
                          color: _filter == f
                              ? colors.accentClass
                              : colors.borderRule,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: Text(label),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_filter == _AlbumFilter.byPet)
            petsAsync.when(
              data: (pets) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: DropdownButtonFormField<int?>(
                  initialValue: _petId,
                  decoration: const InputDecoration(
                    labelText: '宠物',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('全部宠物')),
                    for (final p in pets)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: (v) => setState(() => _petId = v),
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          if (_filter == _AlbumFilter.bySpecies)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: DropdownButtonFormField<String?>(
                initialValue: _speciesCode,
                decoration: const InputDecoration(
                  labelText: '物种',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('全部物种')),
                  for (final e in speciesMap.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _speciesCode = v),
              ),
            ),
          Expanded(
            child: albumAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) {
                var list = items;
                if (_filter == _AlbumFilter.byPet && _petId != null) {
                  list = list.where((e) => e.pet.id == _petId).toList();
                }
                if (_filter == _AlbumFilter.bySpecies &&
                    _speciesCode != null) {
                  list =
                      list.where((e) => e.pet.species == _speciesCode).toList();
                }
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: '相册还是空的，点右上角添加照片。',
                      actionLabel: '添加照片',
                      onAction: _addPhoto,
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return _AlbumThumb(
                      path: item.photo.path,
                      caption: item.pet.name,
                      onTap: () => _openPhoto(item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumThumb extends StatelessWidget {
  const _AlbumThumb({
    required this.path,
    required this.caption,
    required this.onTap,
  });

  final String path;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: colors.borderRule),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: FutureBuilder<File?>(
          future: PetAvatarStorage.resolveExisting(path),
          builder: (context, snap) {
            final file = snap.data;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (file != null)
                  Image.file(file, fit: BoxFit.cover)
                else
                  Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: colors.textMuted),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    color: colors.header.withValues(alpha: 0.72),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textOnHeader,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
