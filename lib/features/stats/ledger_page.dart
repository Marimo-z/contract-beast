import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/empty_dossier.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';

final ledgerExpensesProvider = StreamProvider<List<ExpenseWithPet>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchAll();
});

class LedgerPage extends ConsumerStatefulWidget {
  const LedgerPage({super.key});

  @override
  ConsumerState<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends ConsumerState<LedgerPage> {
  int? _petId;
  String? _category;

  String _fmtAmount(double v) {
    final f = NumberFormat('#,##0.##', 'zh_CN');
    return '¥${f.format(v)}';
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final async = ref.watch(ledgerExpensesProvider);
    final pets = ref.watch(petRepositoryProvider).watchPets(includeArchived: true);

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'LEDGER',
            title: '账本',
            subtitle: '宠物花销记录',
            stamp: HeaderOutlineButton(
              label: '记账',
              onPressed: () => context.push('/stats/ledger/new'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: StreamBuilder(
              stream: pets,
              builder: (context, snap) {
                final petList = snap.data ?? const [];
                return Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        initialValue: _petId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: '宠物',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('全部宠物'),
                          ),
                          for (final p in petList)
                            DropdownMenuItem<int?>(
                              value: p.id,
                              child: Text(
                                p.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _petId = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: '分类',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('全部分类'),
                          ),
                          for (final c in ExpenseCategoryDict.items)
                            DropdownMenuItem<String?>(
                              value: c.code,
                              child: Text(c.label),
                            ),
                        ],
                        onChanged: (v) => setState(() => _category = v),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) {
                final filtered = items.where((e) {
                  if (_petId != null && e.expense.petId != _petId) return false;
                  if (_category != null && e.expense.category != _category) {
                    return false;
                  }
                  return true;
                }).toList();

                final total = filtered.fold<double>(
                  0,
                  (sum, e) => sum + e.expense.amount,
                );

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: EmptyDossier(
                      message: items.isEmpty
                          ? '还没有花销记录。记下第一笔吧。'
                          : '没有匹配的花销。',
                      actionLabel: '记账',
                      onAction: () => context.push('/stats/ledger/new'),
                    ),
                  );
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: BorderSide(color: colors.borderRule),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Text(
                                '合计 ${filtered.length} 笔',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _fmtAmount(total),
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final e = item.expense;
                          final cat = findDict(
                                ExpenseCategoryDict.items,
                                e.category,
                              )?.label ??
                              e.category;
                          return Material(
                            color: colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                              side: BorderSide(color: colors.borderRule),
                            ),
                            child: ListTile(
                              title: Text('${item.pet.name} · $cat'),
                              subtitle: Text(
                                [
                                  _fmtDate(e.occurredAt),
                                  if (e.note != null &&
                                      e.note!.trim().isNotEmpty)
                                    e.note!.trim(),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: Text(
                                _fmtAmount(e.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () =>
                                  context.push('/stats/ledger/${e.id}/edit'),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
