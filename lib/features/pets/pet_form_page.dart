import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/file_header_bar.dart';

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
  final _speciesCtrl = TextEditingController();

  String _gender = 'unknown';
  String _speciesCode = 'other';
  DateTime? _birthday;
  DateTime? _adoptedAt;
  Pet? _editing;
  bool _loading = false;

  bool get isEdit => widget.petId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      _load();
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
      _birthday = pet.birthday;
      _adoptedAt = pet.adoptedAt;
      final known = findDict(SpeciesDict.items, pet.species);
      if (known != null) {
        _speciesCode = known.code;
        _speciesCtrl.text = '';
      } else if (pet.species.isNotEmpty) {
        _speciesCode = 'other';
        _speciesCtrl.text = pet.species;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    _noteCtrl.dispose();
    _speciesCtrl.dispose();
    super.dispose();
  }

  String get _resolvedSpecies {
    if (_speciesCode == 'other' && _speciesCtrl.text.trim().isNotEmpty) {
      return _speciesCtrl.text.trim();
    }
    return _speciesCode;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(petRepositoryProvider);
      if (isEdit && _editing != null) {
        await repo.save(
          _editing!.copyWith(
            name: _nameCtrl.text.trim(),
            species: _resolvedSpecies,
            breed: Value(
              _breedCtrl.text.trim().isEmpty ? null : _breedCtrl.text.trim(),
            ),
            gender: _gender,
            birthday: Value(_birthday),
            adoptedAt: Value(_adoptedAt),
            note: Value(
              _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            ),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('已保存')),
          );
          context.pop();
        }
      } else {
        final id = await repo.create(
          name: _nameCtrl.text.trim(),
          species: _resolvedSpecies,
          breed: _breedCtrl.text.trim().isEmpty ? null : _breedCtrl.text.trim(),
          gender: _gender,
          birthday: _birthday,
          adoptedAt: _adoptedAt,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('档案已建立')),
          );
          context.go('/pets/$id');
        }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: isEdit ? 'EDIT-OBJECT' : 'NEW-OBJECT',
            title: isEdit ? '编辑档案' : '新建档案',
            subtitle: '必填仅昵称，其余可稍后补充',
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: '昵称 *'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? '请填写昵称' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _speciesCode,
                    decoration: const InputDecoration(labelText: '物种'),
                    items: [
                      for (final item in SpeciesDict.items)
                        DropdownMenuItem(
                          value: item.code,
                          child: Text(item.label),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => _speciesCode = v ?? 'other'),
                  ),
                  if (_speciesCode == 'other') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _speciesCtrl,
                      decoration: const InputDecoration(labelText: '自定义物种'),
                    ),
                  ],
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
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _loading ? null : _save,
            child: Text(_loading ? '保存中…' : '保存档案'),
          ),
        ),
      ),
    );
  }
}
