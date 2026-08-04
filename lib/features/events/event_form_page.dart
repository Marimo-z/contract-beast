import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/file_header_bar.dart';

class EventFormPage extends ConsumerStatefulWidget {
  const EventFormPage({
    super.key,
    this.initialTypeCode,
    this.initialPetId,
  });

  final String? initialTypeCode;
  final int? initialPetId;

  @override
  ConsumerState<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends ConsumerState<EventFormPage> {
  final _noteCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _careCtrl = TextEditingController();
  final _medicineCtrl = TextEditingController();
  final _moodCtrl = TextEditingController();

  List<Pet> _pets = [];
  int? _petId;
  String _typeCode = EventTypeDict.feed;
  DateTime _occurredAt = DateTime.now();
  String _weightUnit = 'g';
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
    final pets = await ref
        .read(petRepositoryProvider)
        .watchPets()
        .first;
    final latest = await ref.read(petRepositoryProvider).latestUsed();
    final unit = await ref
        .read(settingsRepositoryProvider)
        .get('weight_unit', fallback: 'g');
    if (!mounted) return;
    setState(() {
      _pets = pets;
      _petId = widget.initialPetId ?? latest?.id ?? (pets.isEmpty ? null : pets.first.id);
      _weightUnit = unit;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _foodCtrl.dispose();
    _amountCtrl.dispose();
    _weightCtrl.dispose();
    _careCtrl.dispose();
    _medicineCtrl.dispose();
    _moodCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _payload() {
    switch (_typeCode) {
      case EventTypeDict.feed:
        return {
          'food': _foodCtrl.text.trim(),
          'amount': _amountCtrl.text.trim(),
          'unit': '',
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
      default:
        return {};
    }
  }

  Future<void> _save() async {
    if (_petId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先创建宠物档案')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final payload = _payload();
      final summary = EventRepository.buildSummary(_typeCode, payload);
      await ref.read(eventRepositoryProvider).create(
            petId: _petId!,
            eventTypeCode: _typeCode,
            occurredAt: _occurredAt,
            summary: summary,
            note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            payload: payload,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已记录')),
        );
        context.pop();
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

    final typeLabel =
        findDict(EventTypeDict.items, _typeCode)?.label ?? _typeCode;

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'NEW-INCIDENT',
            title: '记录事件',
            subtitle: typeLabel,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                if (_pets.isEmpty)
                  const Text('暂无宠物，请先建档。')
                else
                  DropdownButtonFormField<int>(
                    initialValue: _petId,
                    decoration: const InputDecoration(labelText: '宠物'),
                    items: [
                      for (final p in _pets)
                        DropdownMenuItem(value: p.id, child: Text(p.name)),
                    ],
                    onChanged: (v) => setState(() => _petId = v),
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _typeCode,
                  decoration: const InputDecoration(labelText: '事件类型'),
                  items: [
                    for (final item in EventTypeDict.items)
                      DropdownMenuItem(
                        value: item.code,
                        child: Text(item.label),
                      ),
                  ],
                  onChanged: (v) =>
                      setState(() => _typeCode = v ?? EventTypeDict.feed),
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
            child: Text(_loading ? '保存中…' : '保存记录'),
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
            decoration: const InputDecoration(labelText: '数量'),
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
      default:
        return const [];
    }
  }
}
