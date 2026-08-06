import 'package:collection/collection.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../services/reminder_notification_service.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';

class ReminderFormPage extends ConsumerStatefulWidget {
  const ReminderFormPage({super.key, this.reminderId});

  final int? reminderId;

  @override
  ConsumerState<ReminderFormPage> createState() => _ReminderFormPageState();
}

class _ReminderFormPageState extends ConsumerState<ReminderFormPage> {
  List<Pet> _pets = [];
  List<EventType> _types = [];
  int? _petId;
  String _typeCode = EventTypeDict.feed;
  final _intervalCtrl = TextEditingController(text: '0');
  final _titleCtrl = TextEditingController();
  DateTime _nextDue = dateOnly(DateTime.now());
  TimeOfDay _remindAt = const TimeOfDay(hour: 9, minute: 0);
  bool _enabled = true;
  bool _ready = false;
  bool _loading = false;
  Reminder? _editing;

  bool get isEdit => widget.reminderId != null;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pets = await ref.read(petRepositoryProvider).watchPets().first;
    Reminder? editing;
    if (isEdit) {
      editing = await ref
          .read(reminderRepositoryProvider)
          .getById(widget.reminderId!);
    }

    final petId = editing?.petId ?? (pets.isEmpty ? null : pets.first.id);
    final pet = pets.where((p) => p.id == petId).firstOrNull;
    final types = pet == null || pet.species.isEmpty
        ? await ref.read(eventRepositoryProvider).watchCommonTypes().first
        : await ref.read(eventRepositoryProvider).typesForSpecies(pet.species);

    if (!mounted) return;

    setState(() {
      _pets = pets;
      _types = types;
      if (editing != null) {
        _editing = editing;
        _petId = editing.petId;
        _typeCode = editing.eventTypeCode;
        _intervalCtrl.text = '${editing.intervalDays}';
        _titleCtrl.text = editing.title ?? '';
        _nextDue = dateOnly(editing.nextDueDate);
        _remindAt = TimeOfDay(
          hour: editing.remindHour,
          minute: editing.remindMinute,
        );
        _enabled = editing.enabled;
        if (!types.any((t) => t.code == _typeCode) && types.isNotEmpty) {
          _typeCode = types.first.code;
        }
      } else {
        _petId = petId;
        if (types.isNotEmpty) {
          _typeCode = types.any((t) => t.code == EventTypeDict.feed)
              ? EventTypeDict.feed
              : types.first.code;
        }
      }
      _ready = true;
    });

    await ref.read(reminderNotificationServiceProvider).requestPermission();
  }

  @override
  void dispose() {
    _intervalCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDue,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked == null) return;
    setState(() => _nextDue = dateOnly(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _remindAt,
    );
    if (picked == null) return;
    setState(() => _remindAt = picked);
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
  }

  Future<void> _save() async {
    if (_petId == null) {
      showAppSnack(context, '请选择宠物');
      return;
    }
    final interval = int.tryParse(_intervalCtrl.text.trim()) ?? -1;
    if (interval < 0) {
      showAppSnack(context, '间隔天数不能为负数');
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(reminderRepositoryProvider);
      final title = _titleCtrl.text.trim();
      if (isEdit && _editing != null) {
        await repo.update(
          _editing!.copyWith(
            petId: _petId!,
            eventTypeCode: _typeCode,
            intervalDays: interval,
            nextDueDate: _nextDue,
            remindHour: _remindAt.hour,
            remindMinute: _remindAt.minute,
            enabled: _enabled,
            title: Value(title.isEmpty ? null : title),
          ),
        );
      } else {
        await repo.create(
          petId: _petId!,
          eventTypeCode: _typeCode,
          intervalDays: interval,
          nextDueDate: _nextDue,
          remindHour: _remindAt.hour,
          remindMinute: _remindAt.minute,
          title: title.isEmpty ? null : title,
          enabled: _enabled,
        );
      }
      await ref.read(reminderNotificationServiceProvider).resyncAll();
      if (mounted) {
        showAppSnack(context, '已保存');
        context.pop();
      }
    } catch (e) {
      if (mounted) showAppSnack(context, '保存失败：$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete() async {
    if (_editing == null) return;
    final ok = await showAppConfirm(
      context,
      title: '删除待办',
      message: '确认删除该循环待办？',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(reminderRepositoryProvider).delete(_editing!.id);
    await ref.read(reminderNotificationServiceProvider).cancel(_editing!.id);
    await ref.read(reminderNotificationServiceProvider).resyncAll();
    if (mounted) {
      showAppSnack(context, '已删除');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: isEdit ? 'EDIT-REMINDER' : 'NEW-REMINDER',
            title: isEdit ? '编辑待办' : '新建待办',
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
                    onChanged: _reloadTypesForPet,
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('type-$_typeCode-${_types.length}'),
                  initialValue: _types.any((t) => t.code == _typeCode)
                      ? _typeCode
                      : (_types.isEmpty ? null : _types.first.code),
                  decoration: const InputDecoration(labelText: '事件类型'),
                  items: [
                    for (final t in _types)
                      DropdownMenuItem(value: t.code, child: Text(t.name)),
                  ],
                  onChanged: (v) =>
                      setState(() => _typeCode = v ?? EventTypeDict.feed),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _intervalCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: '间隔天数',
                            hintText: '0 = 一次性（完成后关闭）',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _IntervalStepButton(
                        tooltip: '减少',
                        icon: Icons.remove,
                        onPressed: () {
                          final v =
                              int.tryParse(_intervalCtrl.text.trim()) ?? 0;
                          setState(() {
                            _intervalCtrl.text = '${(v - 1).clamp(0, 9999)}';
                          });
                        },
                      ),
                      const SizedBox(width: 6),
                      _IntervalStepButton(
                        tooltip: '增加',
                        icon: Icons.add,
                        onPressed: () {
                          final v =
                              int.tryParse(_intervalCtrl.text.trim()) ?? 0;
                          setState(() {
                            _intervalCtrl.text = '${(v + 1).clamp(0, 9999)}';
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('下次提醒日'),
                  subtitle: Text(
                    '${_nextDue.year}-${_nextDue.month.toString().padLeft(2, '0')}-${_nextDue.day.toString().padLeft(2, '0')}',
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDue,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('提醒时刻'),
                  subtitle: Text(_remindAt.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: _pickTime,
                ),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: '标题（可选）',
                    hintText: '默认：宠物 · 事件类型',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('启用提醒'),
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _delete,
                    child: const Text('删除待办'),
                  ),
                ],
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
            child: Text(_loading ? '保存中…' : '保存'),
          ),
        ),
      ),
    );
  }
}

/// 与间隔天数输入框等高的正方形加减按钮
class _IntervalStepButton extends StatelessWidget {
  const _IntervalStepButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Tooltip(
        message: tooltip,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Icon(icon, size: 22),
        ),
      ),
    );
  }
}
