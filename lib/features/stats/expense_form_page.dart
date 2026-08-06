import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dicts/app_dicts.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';

class ExpenseFormPage extends ConsumerStatefulWidget {
  const ExpenseFormPage({super.key, this.expenseId});

  final int? expenseId;

  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  List<Pet> _pets = [];
  int? _petId;
  String _category = ExpenseCategoryDict.food;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _occurredAt = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  bool _ready = false;
  bool _loading = false;

  bool get isEdit => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pets =
        await ref.read(petRepositoryProvider).watchPets(includeArchived: true).first;
    Expense? editing;
    if (isEdit) {
      editing =
          await ref.read(expenseRepositoryProvider).getById(widget.expenseId!);
    }

    if (!mounted) return;
    setState(() {
      _pets = pets;
      if (editing != null) {
        _petId = editing.petId;
        _category = editing.category;
        _amountCtrl.text = _trimAmount(editing.amount);
        _noteCtrl.text = editing.note ?? '';
        _occurredAt = DateTime(
          editing.occurredAt.year,
          editing.occurredAt.month,
          editing.occurredAt.day,
        );
      } else {
        _petId = pets.isEmpty ? null : pets.first.id;
      }
      _ready = true;
    });
  }

  String _trimAmount(double v) {
    if (v == v.roundToDouble()) return '${v.toInt()}';
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(
          RegExp(r'\.$'),
          '',
        );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _occurredAt = picked);
    }
  }

  Future<void> _save() async {
    if (_petId == null) {
      showAppSnack(context, '请选择宠物');
      return;
    }
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      showAppSnack(context, '请输入有效金额');
      return;
    }
    setState(() => _loading = true);
    try {
      final note = _noteCtrl.text.trim();
      final repo = ref.read(expenseRepositoryProvider);
      if (isEdit) {
        await repo.update(
          id: widget.expenseId!,
          petId: _petId!,
          category: _category,
          amount: amount,
          occurredAt: _occurredAt,
          note: note.isEmpty ? null : note,
        );
      } else {
        await repo.create(
          petId: _petId!,
          category: _category,
          amount: amount,
          occurredAt: _occurredAt,
          note: note.isEmpty ? null : note,
        );
      }
      if (!mounted) return;
      showAppSnack(context, '已保存');
      context.pop();
    } catch (e) {
      if (mounted) showAppSnack(context, '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这笔花销？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(expenseRepositoryProvider).delete(widget.expenseId!);
    if (!mounted) return;
    showAppSnack(context, '已删除');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: isEdit ? 'LEDGER-EDIT' : 'LEDGER-NEW',
            title: isEdit ? '编辑花销' : '记一笔',
            subtitle: '宠物花销',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_pets.isEmpty)
                  const Text('暂无宠物，请先建档。')
                else
                  DropdownButtonFormField<int>(
                    initialValue: _pets.any((p) => p.id == _petId)
                        ? _petId
                        : _pets.first.id,
                    decoration: const InputDecoration(labelText: '宠物 *'),
                    items: [
                      for (final p in _pets)
                        DropdownMenuItem(value: p.id, child: Text(p.name)),
                    ],
                    onChanged: (v) => setState(() => _petId = v),
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: ExpenseCategoryDict.items
                          .any((c) => c.code == _category)
                      ? _category
                      : ExpenseCategoryDict.food,
                  decoration: const InputDecoration(labelText: '分类'),
                  items: [
                    for (final c in ExpenseCategoryDict.items)
                      DropdownMenuItem(value: c.code, child: Text(c.label)),
                  ],
                  onChanged: (v) =>
                      setState(() => _category = v ?? ExpenseCategoryDict.food),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(
                    labelText: '金额（元）*',
                    hintText: '',
                  ),
                ),
                const SizedBox(height: 4),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('消费日期'),
                  subtitle: Text(
                    '${_occurredAt.year}-${_occurredAt.month.toString().padLeft(2, '0')}-${_occurredAt.day.toString().padLeft(2, '0')}',
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '备注（可选）',
                    hintText: '',
                  ),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _delete,
                    child: const Text('删除'),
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
