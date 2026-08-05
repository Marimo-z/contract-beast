import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../services/reminder_notification_service.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';

class EventFormPage extends ConsumerStatefulWidget {
  const EventFormPage({
    super.key,
    this.initialTypeCode,
    this.initialPetId,
    this.completeReminderId,
  });

  final String? initialTypeCode;
  final int? initialPetId;
  /// 从日程「完成」进入：保存后推进该待办，并锁定宠物/类型
  final int? completeReminderId;

  @override
  ConsumerState<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends ConsumerState<EventFormPage> {
  final _noteCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _massCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _careCtrl = TextEditingController();
  final _medicineCtrl = TextEditingController();
  final _moodCtrl = TextEditingController();
  final _customTitleCtrl = TextEditingController();

  List<Pet> _pets = [];
  List<EventType> _types = [];
  int? _petId;
  String _typeCode = EventTypeDict.feed;
  DateTime _occurredAt = DateTime.now();
  String _weightUnit = 'g';
  String _massUnit = 'g';
  bool _finished = true;
  bool _loading = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _typeCode = widget.initialTypeCode ?? EventTypeDict.feed;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pets = await ref.read(petRepositoryProvider).watchPets().first;
    final latest = await ref.read(petRepositoryProvider).latestUsed();
    final unit = await ref
        .read(settingsRepositoryProvider)
        .get(AppConstants.settingWeightUnit, fallback: 'g');
    if (!mounted) return;

    final petId =
        widget.initialPetId ?? latest?.id ?? (pets.isEmpty ? null : pets.first.id);
    final pet = pets.where((p) => p.id == petId).firstOrNull;
    final types = pet == null || pet.species.isEmpty
        ? await ref.read(eventRepositoryProvider).watchCommonTypes().first
        : await ref.read(eventRepositoryProvider).typesForSpecies(pet.species);

    final preferred = widget.initialTypeCode ?? EventTypeDict.feed;
    final hasPreferred = types.any((t) => t.code == preferred);

    setState(() {
      _pets = pets;
      _types = types;
      _petId = petId;
      _typeCode = hasPreferred
          ? preferred
          : (types.isEmpty ? EventTypeDict.feed : types.first.code);
      _weightUnit = unit;
      _massUnit = unit;
      _ready = true;
    });
    await _fillFromLastRecord();
  }

  Future<void> _reloadTypesForPet(int? petId) async {
    final pet = _pets.where((p) => p.id == petId).firstOrNull;
    final types = pet == null || pet.species.isEmpty
        ? await ref.read(eventRepositoryProvider).watchCommonTypes().first
        : await ref.read(eventRepositoryProvider).typesForSpecies(pet.species);
    if (!mounted) return;
    setState(() {
      _petId = petId;
      _types = types;
      if (!types.any((t) => t.code == _typeCode)) {
        _typeCode = types.isEmpty ? EventTypeDict.feed : types.first.code;
      }
    });
    await _fillFromLastRecord();
  }

  void _clearTypeFields() {
    _foodCtrl.clear();
    _amountCtrl.clear();
    _massCtrl.clear();
    _weightCtrl.clear();
    _careCtrl.clear();
    _medicineCtrl.clear();
    _moodCtrl.clear();
    _customTitleCtrl.clear();
    _noteCtrl.clear();
    _finished = true;
  }

  void _applyPayload(Map<String, dynamic> map) {
    switch (_typeCode) {
      case EventTypeDict.feed:
        _foodCtrl.text = '${map['food'] ?? ''}';
        _amountCtrl.text = '${map['amount'] ?? ''}';
        _massCtrl.text = '${map['mass'] ?? ''}';
        final mu = map['massUnit']?.toString();
        if (mu == 'g' || mu == 'kg') _massUnit = mu!;
        _finished = map['finished'] != false;
      case EventTypeDict.weight:
        final value = map['value'];
        _weightCtrl.text = value == null ? '' : '$value';
        final wu = map['unit']?.toString();
        if (wu == 'g' || wu == 'kg') _weightUnit = wu!;
      case EventTypeDict.care:
        _careCtrl.text = '${map['item'] ?? ''}';
      case EventTypeDict.medical:
        _medicineCtrl.text = '${map['medicine'] ?? ''}';
      case EventTypeDict.observe:
        _moodCtrl.text = '${map['mood'] ?? ''}';
      case EventTypeDict.breed:
        _customTitleCtrl.text = '${map['title'] ?? ''}';
      default:
        _customTitleCtrl.text = '${map['title'] ?? ''}';
    }
  }

  Future<void> _fillFromLastRecord() async {
    if (_petId == null) return;
    final last = await ref.read(eventRepositoryProvider).latestForPetAndType(
          petId: _petId!,
          eventTypeCode: _typeCode,
        );
    if (!mounted) return;
    _clearTypeFields();
    if (last != null) {
      try {
        final map = jsonDecode(last.payloadJson) as Map<String, dynamic>;
        _applyPayload(map);
        _noteCtrl.text = last.note ?? '';
      } catch (_) {}
    }
    setState(() {});
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _foodCtrl.dispose();
    _amountCtrl.dispose();
    _massCtrl.dispose();
    _weightCtrl.dispose();
    _careCtrl.dispose();
    _medicineCtrl.dispose();
    _moodCtrl.dispose();
    _customTitleCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _payload() {
    switch (_typeCode) {
      case EventTypeDict.feed:
        return {
          'food': _foodCtrl.text.trim(),
          'amount': _amountCtrl.text.trim(),
          'unit': '份',
          'mass': _massCtrl.text.trim(),
          'massUnit': _massUnit,
          'finished': _finished,
        };
      case EventTypeDict.weight:
        return {
          'value': double.tryParse(_weightCtrl.text.trim()),
          'unit': _weightUnit,
        };
      case EventTypeDict.care:
        return {'item': _careCtrl.text.trim()};
      case EventTypeDict.medical:
        return {'medicine': _medicineCtrl.text.trim()};
      case EventTypeDict.observe:
        return {'mood': _moodCtrl.text.trim()};
      case EventTypeDict.breed:
        return {
          'title': _customTitleCtrl.text.trim().isEmpty
              ? '繁殖记录'
              : _customTitleCtrl.text.trim(),
        };
      default:
        return {
          'title': _customTitleCtrl.text.trim().isEmpty
              ? (_types.where((t) => t.code == _typeCode).firstOrNull?.name ??
                  '其他记录')
              : _customTitleCtrl.text.trim(),
        };
    }
  }

  bool get _fromReminder => widget.completeReminderId != null;

  String? _validatePayload() {
    switch (_typeCode) {
      case EventTypeDict.feed:
        if (_foodCtrl.text.trim().isEmpty) return '请填写食物名称';
        return null;
      case EventTypeDict.weight:
        if (double.tryParse(_weightCtrl.text.trim()) == null) {
          return '请填写体重数值';
        }
        return null;
      case EventTypeDict.care:
        if (_careCtrl.text.trim().isEmpty) return '请填写护理项目';
        return null;
      case EventTypeDict.medical:
        if (_medicineCtrl.text.trim().isEmpty) return '请填写药名 / 说明';
        return null;
      default:
        return null;
    }
  }

  Future<void> _save() async {
    if (_petId == null) {
      showAppSnack(context, '请先创建宠物档案');
      return;
    }
    final error = _validatePayload();
    if (error != null) {
      showAppSnack(context, error);
      return;
    }
    setState(() => _loading = true);
    try {
      final payload = {
        ..._payload(),
        if (_fromReminder) ...{
          'source': 'reminder',
          'reminderId': widget.completeReminderId,
        },
      };
      final summary = EventRepository.buildSummary(_typeCode, payload);
      await ref.read(eventRepositoryProvider).create(
            petId: _petId!,
            eventTypeCode: _typeCode,
            occurredAt: _occurredAt,
            summary: summary,
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            payload: payload,
          );
      if (_fromReminder) {
        await ref
            .read(reminderRepositoryProvider)
            .advanceAfterComplete(widget.completeReminderId!);
      } else {
        await ref.read(reminderRepositoryProvider).advanceMatchingEvent(
              petId: _petId!,
              eventTypeCode: _typeCode,
              occurredAt: _occurredAt,
            );
      }
      await ref.read(reminderNotificationServiceProvider).resyncAll();
      if (mounted) {
        showAppSnack(context, _fromReminder ? '已完成并记入事件' : '已记录');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, '保存失败：$e');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final typeLabel = _types
            .where((t) => t.code == _typeCode)
            .map((t) => t.name)
            .firstOrNull ??
        _typeCode;

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: _fromReminder ? 'COMPLETE-TASK' : 'NEW-INCIDENT',
            title: _fromReminder ? '完成待办' : '记录事件',
            subtitle: typeLabel,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                if (_pets.isEmpty)
                  const Text('暂无宠物，请先建档。')
                else if (_fromReminder)
                  InputDecorator(
                    decoration: const InputDecoration(labelText: '宠物'),
                    child: Text(
                      _pets.where((p) => p.id == _petId).firstOrNull?.name ??
                          '—',
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _petId,
                    decoration: const InputDecoration(labelText: '宠物'),
                    items: [
                      for (final p in _pets)
                        DropdownMenuItem(value: p.id, child: Text(p.name)),
                    ],
                    onChanged: (v) => _reloadTypesForPet(v),
                  ),
                const SizedBox(height: 12),
                if (_fromReminder)
                  InputDecorator(
                    decoration: const InputDecoration(labelText: '事件类型'),
                    child: Text(typeLabel),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey(
                      'type-$_typeCode-${_types.map((e) => e.id).join()}',
                    ),
                    initialValue: _types.any((t) => t.code == _typeCode)
                        ? _typeCode
                        : (_types.isEmpty ? null : _types.first.code),
                    decoration: const InputDecoration(labelText: '事件类型'),
                    items: [
                      for (final item in _types)
                        DropdownMenuItem(
                          value: item.code,
                          child: Text(item.name),
                        ),
                    ],
                    onChanged: (v) async {
                      setState(() => _typeCode = v ?? EventTypeDict.feed);
                      await _fillFromLastRecord();
                    },
                  ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('发生时间'),
                  subtitle: Text(_occurredAt.toString().substring(0, 16)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _occurredAt,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (date == null || !mounted) return;
                    final time = await showTimePicker(
                      context: this.context,
                      initialTime: TimeOfDay.fromDateTime(_occurredAt),
                    );
                    if (time == null || !mounted) return;
                    setState(() {
                      _occurredAt = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time.hour,
                        time.minute,
                      );
                    });
                  },
                ),
                const SizedBox(height: 8),
                ..._buildTypeFields(),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: '备注'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _loading || _pets.isEmpty ? null : _save,
            child: Text(
              _loading
                  ? '保存中…'
                  : (_fromReminder ? '完成并保存' : '保存记录'),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTypeFields() {
    switch (_typeCode) {
      case EventTypeDict.feed:
        return [
          TextField(
            controller: _foodCtrl,
            decoration: const InputDecoration(labelText: '食物名称'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '数量（份）',
              hintText: '次数 / 份数',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _massCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '质量',
                    hintText: '可选',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('mass-$_massUnit'),
                  initialValue: _massUnit,
                  decoration: const InputDecoration(labelText: '单位'),
                  items: const [
                    DropdownMenuItem(value: 'g', child: Text('g')),
                    DropdownMenuItem(value: 'kg', child: Text('kg')),
                  ],
                  onChanged: (v) => setState(() => _massUnit = v ?? 'g'),
                ),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('是否吃完'),
            value: _finished,
            onChanged: (v) => setState(() => _finished = v),
          ),
        ];
      case EventTypeDict.weight:
        return [
          TextField(
            controller: _weightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '体重 ($_weightUnit)'),
          ),
        ];
      case EventTypeDict.care:
        return [
          TextField(
            controller: _careCtrl,
            decoration: const InputDecoration(labelText: '护理项目'),
          ),
        ];
      case EventTypeDict.medical:
        return [
          TextField(
            controller: _medicineCtrl,
            decoration: const InputDecoration(labelText: '药名 / 说明'),
          ),
        ];
      case EventTypeDict.observe:
        return [
          TextField(
            controller: _moodCtrl,
            decoration: const InputDecoration(labelText: '精神状态'),
          ),
        ];
      case EventTypeDict.breed:
        return [
          TextField(
            controller: _customTitleCtrl,
            decoration: const InputDecoration(
              labelText: '摘要',
              hintText: '如：交配 / 产卵 / 孵化',
            ),
          ),
        ];
      default:
        return [
          TextField(
            controller: _customTitleCtrl,
            decoration: const InputDecoration(labelText: '摘要标题'),
          ),
        ];
    }
  }
}
