import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avatar/avatar_catalog.dart';
import '../../core/avatar/avatar_style.dart';
import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../services/pet_avatar_storage.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/avatar_style_picker.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/personality_icon.dart';
import '../settings/species_page.dart';

class PetFormPage extends ConsumerStatefulWidget {
  const PetFormPage({super.key, this.petId});

  final int? petId;

  @override
  ConsumerState<PetFormPage> createState() => _PetFormPageState();
}

class _PetFormPageState extends ConsumerState<PetFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _breedCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String _gender = 'unknown';
  String _status = PetStatusDict.active;
  String? _speciesCode;
  String? _personality;
  DateTime? _birthday;
  DateTime? _adoptedAt;
  Pet? _editing;
  bool _loading = false;
  bool _loaded = false;

  /// 已保存的相对路径
  String? _avatarPath;
  /// 新选中、尚未写入磁盘的压缩前/后预览字节（已压缩）
  Uint8List? _pendingAvatarBytes;
  bool _clearAvatar = false;
  String? _avatarIconId;
  String? _avatarBgId;
  /// 用户是否单独选过图标/底色；未选时预览跟物种默认
  bool _styleCustomized = false;

  bool get isEdit => widget.petId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      _load();
    } else {
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final pet = await ref.read(petRepositoryProvider).getById(widget.petId!);
    if (pet == null || !mounted) return;
    setState(() {
      _editing = pet;
      _nameCtrl.text = pet.name;
      _breedCtrl.text = pet.breed ?? '';
      _noteCtrl.text = pet.note ?? '';
      _gender = pet.gender;
      _status = pet.status;
      _birthday = pet.birthday;
      _adoptedAt = pet.adoptedAt;
      _speciesCode = pet.species.isEmpty ? null : pet.species;
      _personality = pet.personality;
      _avatarPath = pet.avatarPath;
      _avatarIconId = pet.avatarIconId;
      _avatarBgId = pet.avatarBgId;
      _styleCustomized =
          (pet.avatarIconId != null && pet.avatarIconId!.trim().isNotEmpty) ||
          (pet.avatarBgId != null && pet.avatarBgId!.trim().isNotEmpty);
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (result == null || result.files.isEmpty) return;
    final platformFile = result.files.first;
    try {
      final bytes = await platformFile.xFile.readAsBytes();
      if (bytes.lengthInBytes > PetAvatarStorage.maxSourceBytes) {
        throw StateError(
          '图片过大（>${PetAvatarStorage.maxSourceBytes ~/ (1024 * 1024)}MB）',
        );
      }
      final compressed = PetAvatarStorage.compressBytes(bytes);
      if (!mounted) return;
      setState(() {
        _pendingAvatarBytes = compressed;
        _clearAvatar = false;
      });
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    }
  }

  void _clearPhoto() {
    setState(() {
      _pendingAvatarBytes = null;
      _clearAvatar = true;
      _avatarPath = null;
    });
  }

  Future<void> _save(List<SpeciesRow> species) async {
    if (!_formKey.currentState!.validate()) return;
    final code = _speciesCode ?? (species.isEmpty ? null : species.first.code);
    if (code == null) {
      showAppSnack(context, '请先在「我的 → 物种管理」中添加物种');
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(petRepositoryProvider);
      if (isEdit && _editing != null) {
        var path = _editing!.avatarPath;
        if (_clearAvatar) {
          await PetAvatarStorage.deleteIfExists(path);
          path = null;
        } else if (_pendingAvatarBytes != null) {
          await PetAvatarStorage.deleteIfExists(path);
          path = await PetAvatarStorage.saveCompressed(
            petId: _editing!.id,
            sourceBytes: _pendingAvatarBytes!,
          );
        }
        await repo.save(
          _editing!.copyWith(
            name: _nameCtrl.text.trim(),
            species: code,
            breed: Value(
              _breedCtrl.text.trim().isEmpty ? null : _breedCtrl.text.trim(),
            ),
            gender: _gender,
            status: _status,
            birthday: Value(_birthday),
            adoptedAt: Value(_adoptedAt),
            note: Value(
              _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            ),
            personality: Value(_personality),
            avatarPath: Value(path),
            avatarIconId: Value(_avatarIconId),
            avatarBgId: Value(_avatarBgId),
          ),
        );
        if (mounted) {
          showAppSnack(context, '已保存');
          context.pop();
        }
      } else {
        final id = await repo.create(
          name: _nameCtrl.text.trim(),
          species: code,
          breed: _breedCtrl.text.trim().isEmpty ? null : _breedCtrl.text.trim(),
          gender: _gender,
          birthday: _birthday,
          adoptedAt: _adoptedAt,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          personality: _personality,
          avatarIconId: _avatarIconId,
          avatarBgId: _avatarBgId,
        );
        if (_pendingAvatarBytes != null) {
          final path = await PetAvatarStorage.saveCompressed(
            petId: id,
            sourceBytes: _pendingAvatarBytes!,
          );
          await repo.setAvatarPath(id, path);
        }
        if (mounted) {
          showAppSnack(context, '档案已建立');
          context.go('/pets/$id');
        }
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, '保存失败：$e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate({required bool birthday}) async {
    final initial = birthday ? _birthday : _adoptedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      if (birthday) {
        _birthday = picked;
      } else {
        _adoptedAt = picked;
      }
    });
  }

  Widget _avatarPreview() {
    final speciesList =
        ref.watch(speciesListProvider).valueOrNull ?? const <SpeciesRow>[];
    final effectiveCode = _speciesCode ??
        (speciesList.isEmpty ? null : speciesList.first.code);

    SpeciesRow? speciesRow;
    for (final s in speciesList) {
      if (s.code == effectiveCode) {
        speciesRow = s;
        break;
      }
    }

    final fallbackIcon = speciesRow?.avatarIconId ??
        (AvatarCatalog.hasIcon(effectiveCode)
            ? effectiveCode!
            : AvatarCatalog.warningIconId);
    final fallbackBg =
        speciesRow?.avatarBgId ?? AvatarCatalog.defaultBgId;
    final displayIcon = _avatarIconId ?? fallbackIcon;
    final displayBg = _avatarBgId ?? fallbackBg;
    final hasPending = _pendingAvatarBytes != null;
    final previewPath =
        (!hasPending && !_clearAvatar && _avatarPath != null)
            ? _avatarPath
            : null;
    final canClearPhoto =
        hasPending || (!_clearAvatar && _avatarPath != null);

    final preview = AvatarStyle(
      photoPath: previewPath,
      photoBytes: hasPending ? _pendingAvatarBytes : null,
      iconId: _styleCustomized ? _avatarIconId : null,
      bgId: _styleCustomized ? _avatarBgId : null,
      speciesCode: effectiveCode,
      speciesPhotoPath: speciesRow?.defaultAvatarPath,
      speciesIconId: speciesRow?.avatarIconId,
      speciesBgId: speciesRow?.avatarBgId,
    );

    return AvatarStylePicker(
      preview: preview,
      selectedIconId: displayIcon,
      selectedBgId: displayBg,
      previewSize: 96,
      actions: [
        avatarActionButton(label: '选择照片', onPressed: _pickAvatar),
        avatarActionButton(
          label: '清除照片',
          onPressed: canClearPhoto ? _clearPhoto : null,
        ),
      ],
      onIconChanged: (id) => setState(() {
        _styleCustomized = true;
        _avatarIconId = id;
        _avatarBgId ??= fallbackBg;
      }),
      onBgChanged: (id) => setState(() {
        _styleCustomized = true;
        _avatarBgId = id;
        _avatarIconId ??= fallbackIcon;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final speciesAsync = ref.watch(speciesVisibleProvider);
    final allSpeciesAsync = ref.watch(speciesListProvider);

    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: isEdit ? 'EDIT-OBJECT' : 'NEW-OBJECT',
            title: isEdit ? '编辑档案' : '新建档案',
          ),
          Expanded(
            child: speciesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (visible) {
                final all = allSpeciesAsync.valueOrNull ?? visible;
                final species = [
                  ...visible,
                  if (_speciesCode != null &&
                      !visible.any((s) => s.code == _speciesCode))
                    ...all.where((s) => s.code == _speciesCode),
                ];
                final selected = (_speciesCode != null &&
                        species.any((s) => s.code == _speciesCode))
                    ? _speciesCode
                    : (species.isEmpty ? null : species.first.code);

                return Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      _avatarPreview(),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: '昵称 *'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? '请填写昵称' : null,
                      ),
                      const SizedBox(height: 12),
                      if (species.isEmpty)
                        const Text('暂无物种，请先到「我的 → 物种管理」添加。')
                      else
                        DropdownButtonFormField<String>(
                          key: ValueKey('species-$selected'),
                          initialValue: selected,
                          decoration: const InputDecoration(labelText: '物种 *'),
                          items: [
                            for (final item in species)
                              DropdownMenuItem(
                                value: item.code,
                                child: Text(item.name),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            _speciesCode = v;
                            if (!_styleCustomized) {
                              _avatarIconId = null;
                              _avatarBgId = null;
                            }
                          }),
                        ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _breedCtrl,
                        decoration: const InputDecoration(labelText: '品种'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: const InputDecoration(labelText: '性别'),
                        items: [
                          for (final item in GenderDict.items)
                            DropdownMenuItem(
                              value: item.code,
                              child: Text(item.label),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => _gender = v ?? 'unknown'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: _personality,
                        decoration: const InputDecoration(labelText: '性格'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('未设置'),
                          ),
                          for (final item in PersonalityDict.items)
                            DropdownMenuItem<String?>(
                              value: item.code,
                              child: PersonalityLabel(item: item),
                            ),
                        ],
                        onChanged: (v) => setState(() => _personality = v),
                      ),
                      if (isEdit) ...[
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('好感度'),
                          subtitle: Text('${_editing?.affinity ?? 0} / 100'),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: PetStatusDict.items
                                  .any((i) => i.code == _status)
                              ? _status
                              : PetStatusDict.active,
                          decoration: const InputDecoration(labelText: '状态'),
                          items: [
                            for (final item in PetStatusDict.items)
                              DropdownMenuItem(
                                value: item.code,
                                child: Text(item.label),
                              ),
                          ],
                          onChanged: (v) => setState(
                            () => _status = v ?? PetStatusDict.active,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('生日'),
                        subtitle: Text(
                          _birthday == null
                              ? '未设置'
                              : _birthday!.toIso8601String().split('T').first,
                        ),
                        trailing: const Icon(Icons.calendar_today_outlined),
                        onTap: () => _pickDate(birthday: true),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('到家日'),
                        subtitle: Text(
                          _adoptedAt == null
                              ? '未设置'
                              : _adoptedAt!.toIso8601String().split('T').first,
                        ),
                        trailing: const Icon(Icons.home_outlined),
                        onTap: () => _pickDate(birthday: false),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _noteCtrl,
                        maxLines: 4,
                        decoration: const InputDecoration(labelText: '备注'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _loading
                ? null
                : () {
                    final species =
                        ref.read(speciesVisibleProvider).valueOrNull ??
                            const [];
                    _save(species);
                  },
            child: Text(_loading ? '保存中…' : '保存档案'),
          ),
        ),
      ),
    );
  }
}
