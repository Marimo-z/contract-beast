import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/utils/pet_age.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/repositories/expense_repository.dart';
import '../../data/repositories/providers.dart';
import '../../data/repositories/reminder_repository.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../../shared/widgets/section_block.dart';
import '../settings/species_page.dart';
import 'stats_chart_prefs.dart';

enum StatsRange { d7, d30, d90 }

extension on StatsRange {
  int get days => switch (this) {
        StatsRange.d7 => 7,
        StatsRange.d30 => 30,
        StatsRange.d90 => 90,
      };

  String get label => switch (this) {
        StatsRange.d7 => '7天',
        StatsRange.d30 => '30天',
        StatsRange.d90 => '90天',
      };
}

final statsRangeProvider = StateProvider<StatsRange>((ref) => StatsRange.d30);

final _petsProvider = StreamProvider<List<Pet>>((ref) {
  return ref.watch(petRepositoryProvider).watchPets();
});

final _eventsProvider = StreamProvider<List<EventWithMeta>>((ref) {
  return ref.watch(eventRepositoryProvider).watchTimeline();
});

final _remindersProvider = StreamProvider<List<ReminderWithMeta>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchAllWithMeta();
});

final _expensesProvider = StreamProvider<List<ExpenseWithPet>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchAll();
});

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final range = ref.watch(statsRangeProvider);
    final category = ref.watch(statsCategoryProvider);
    final petsAsync = ref.watch(_petsProvider);
    final eventsAsync = ref.watch(_eventsProvider);
    final remindersAsync = ref.watch(_remindersProvider);
    final expensesAsync = ref.watch(_expensesProvider);
    final visibleCharts =
        ref.watch(statsVisibleChartsProvider).valueOrNull ??
            {...StatsChartPrefs.allCodes};
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    final today = _day(DateTime.now());
    final from = today.subtract(Duration(days: range.days - 1));

    return Scaffold(
      body: petsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (pets) {
          final events = eventsAsync.valueOrNull ?? const <EventWithMeta>[];
          final reminders =
              remindersAsync.valueOrNull ?? const <ReminderWithMeta>[];
          final expenses =
              expensesAsync.valueOrNull ?? const <ExpenseWithPet>[];

          final inRange = events.where((e) {
            final d = _day(e.event.occurredAt);
            return !d.isBefore(from) && !d.isAfter(today);
          }).toList();

          final dueReminders = reminders.where((item) {
            if (!item.reminder.enabled) return false;
            final due = _day(item.reminder.nextDueDate);
            if (due.isAfter(today)) return false;
            final sn = item.reminder.snoozeUntil;
            if (sn != null && _day(sn).isAfter(today)) return false;
            return true;
          }).length;

          final daily = <DateTime, int>{
            for (var i = 0; i < range.days; i++)
              from.add(Duration(days: i)): 0,
          };
          for (final e in inRange) {
            final d = _day(e.event.occurredAt);
            daily[d] = (daily[d] ?? 0) + 1;
          }
          final dailyList = daily.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key));

          final typeMap = <String, int>{};
          for (final e in inRange) {
            final name = e.eventType.name;
            typeMap[name] = (typeMap[name] ?? 0) + 1;
          }
          final typeList = typeMap.entries
              .map((e) => (name: e.key, count: e.value))
              .toList()
            ..sort((a, b) => b.count.compareTo(a.count));

          final speciesCount = <String, int>{};
          for (final p in pets) {
            final label = speciesMap[p.species] ??
                (p.species.isEmpty ? '未分类' : p.species);
            speciesCount[label] = (speciesCount[label] ?? 0) + 1;
          }
          final speciesList = speciesCount.entries
              .map((e) => (name: e.key, count: e.value))
              .toList()
            ..sort((a, b) => b.count.compareTo(a.count));

          final ageBuckets = <PetAgeBucket, int>{
            for (final b in PetAgeBucket.values) b: 0,
          };
          final ageRoster = <({Pet pet, String ageLabel, int? months})>[];
          for (final p in pets) {
            final bucket = petAgeBucket(p.birthday);
            ageBuckets[bucket] = (ageBuckets[bucket] ?? 0) + 1;
            ageRoster.add((
              pet: p,
              ageLabel: formatPetAge(p.birthday) ?? '未登记生日',
              months: petAgeMonths(p.birthday),
            ));
          }
          ageRoster.sort((a, b) {
            final am = a.months ?? -1;
            final bm = b.months ?? -1;
            return bm.compareTo(am);
          });
          final ageBucketItems = PetAgeBucket.values
              .where((b) => (ageBuckets[b] ?? 0) > 0)
              .map((b) => (name: b.label, count: ageBuckets[b]!))
              .toList();

          final weightByPet = <String, List<EventWithMeta>>{};
          for (final e in inRange.where(
            (x) => x.eventType.code == EventTypeDict.weight,
          )) {
            weightByPet.putIfAbsent(e.pet.name, () => []).add(e);
          }
          String? weightPet;
          var weightBest = 0;
          weightByPet.forEach((name, list) {
            if (list.length > weightBest) {
              weightBest = list.length;
              weightPet = name;
            }
          });
          final weightEvents = [...?weightByPet[weightPet]]
            ..sort((a, b) => a.event.occurredAt.compareTo(b.event.occurredAt));
          final weightSpots = <FlSpot>[];
          for (var i = 0; i < weightEvents.length; i++) {
            final raw = weightEvents[i].event.payloadJson;
            try {
              final map = jsonDecode(raw) as Map<String, dynamic>;
              final v = map['value'];
              final num? n = v is num ? v : num.tryParse('$v');
              if (n != null) {
                weightSpots.add(FlSpot(i.toDouble(), n.toDouble()));
              }
            } catch (_) {}
          }

          final expensesInRange = expenses.where((e) {
            final d = _day(e.expense.occurredAt);
            return !d.isBefore(from) && !d.isAfter(today);
          }).toList();
          final expenseTotal = expensesInRange.fold<double>(
            0,
            (s, e) => s + e.expense.amount,
          );
          final expenseDaily = <DateTime, double>{
            for (var i = 0; i < range.days; i++)
              from.add(Duration(days: i)): 0,
          };
          for (final e in expensesInRange) {
            final d = _day(e.expense.occurredAt);
            expenseDaily[d] = (expenseDaily[d] ?? 0) + e.expense.amount;
          }
          final expenseDailyList = expenseDaily.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key));
          final expenseByCat = <String, double>{};
          for (final e in expensesInRange) {
            final label =
                findDict(ExpenseCategoryDict.items, e.expense.category)
                        ?.label ??
                    e.expense.category;
            expenseByCat[label] = (expenseByCat[label] ?? 0) + e.expense.amount;
          }
          final expenseCatList = expenseByCat.entries
              .map((e) => (name: e.key, amount: e.value))
              .toList()
            ..sort((a, b) => b.amount.compareTo(a.amount));

          bool vis(StatsChartId id) =>
              StatsChartPrefs.isVisible(visibleCharts, id);

          final categoryCharts = category.charts.where(vis).toList();

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              FileHeaderBar(
                itemCode: 'SITE-STATS',
                title: '统计',
                subtitle: '档案数据分析',
                stamp: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeaderOutlineButton(
                      label: '图表',
                      onPressed: () => context.push('/stats/charts'),
                    ),
                    const SizedBox(width: 8),
                    HeaderOutlineButton(
                      label: '账本',
                      onPressed: () => context.push('/stats/ledger'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CategoryTabs(
                      value: category,
                      onChanged: (v) =>
                          ref.read(statsCategoryProvider.notifier).state = v,
                    ),
                    const SizedBox(height: 12),
                    _RangeChips(
                      value: range,
                      onChanged: (v) =>
                          ref.read(statsRangeProvider.notifier).state = v,
                    ),
                    const SizedBox(height: 20),
                    if (categoryCharts.isEmpty)
                      _EmptyChartHint(
                        colors: colors,
                        message: '该分类下暂无开启的图表，可在右上角「图表」中勾选。',
                      )
                    else
                      _buildCategoryContent(
                        category: category,
                        colors: colors,
                        range: range,
                        vis: vis,
                        pets: pets,
                        inRangeCount: inRange.length,
                        dueReminders: dueReminders,
                        dailyList: dailyList,
                        typeList: typeList,
                        speciesList: speciesList,
                        ageBucketItems: ageBucketItems,
                        ageRoster: ageRoster,
                        weightPet: weightPet,
                        weightSpots: weightSpots,
                        expenseTotal: expenseTotal,
                        expenseDailyList: expenseDailyList,
                        expenseCatList: expenseCatList,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCategoryContent({
    required StatsCategory category,
    required AppColors colors,
    required StatsRange range,
    required bool Function(StatsChartId) vis,
    required List<Pet> pets,
    required int inRangeCount,
    required int dueReminders,
    required List<MapEntry<DateTime, int>> dailyList,
    required List<({String name, int count})> typeList,
    required List<({String name, int count})> speciesList,
    required List<({String name, int count})> ageBucketItems,
    required List<({Pet pet, String ageLabel, int? months})> ageRoster,
    required String? weightPet,
    required List<FlSpot> weightSpots,
    required double expenseTotal,
    required List<MapEntry<DateTime, double>> expenseDailyList,
    required List<({String name, double amount})> expenseCatList,
  }) {
    final sections = <Widget>[];

    void addSection(StatsChartId id, Widget child) {
      if (!vis(id)) return;
      if (sections.isNotEmpty) {
        sections.add(_ChartTypeDivider(colors: colors));
      }
      sections.add(child);
    }

    switch (category) {
      case StatsCategory.overview:
        addSection(
          StatsChartId.kpi,
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: '存活',
                  value: '${pets.length}',
                  unit: '只',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiCard(
                  label: range.label,
                  value: '$inRangeCount',
                  unit: '笔',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiCard(
                  label: '待办到期',
                  value: '$dueReminders',
                  unit: '项',
                  emphasize: dueReminders > 0,
                ),
              ),
            ],
          ),
        );
      case StatsCategory.activity:
        addSection(
          StatsChartId.trend,
          SectionBlock(
            title: '记录趋势',
            englishTitle: 'Activity Trend · Line',
            child: SizedBox(
              height: 200,
              child: inRangeCount == 0
                  ? _EmptyChartHint(colors: colors)
                  : _DailyCountLineChart(days: dailyList),
            ),
          ),
        );
        addSection(
          StatsChartId.typeMix,
          SectionBlock(
            title: '事件类型分布',
            englishTitle: 'Type Mix · Pie',
            child: SizedBox(
              height: 200,
              child: typeList.isEmpty
                  ? _EmptyChartHint(colors: colors)
                  : _TypePieChart(items: typeList),
            ),
          ),
        );
      case StatsCategory.pets:
        addSection(
          StatsChartId.speciesMix,
          SectionBlock(
            title: '物种构成',
            englishTitle: 'Species Mix · Pie',
            child: SizedBox(
              height: 200,
              child: speciesList.isEmpty
                  ? _EmptyChartHint(colors: colors)
                  : _TypePieChart(items: speciesList),
            ),
          ),
        );
        addSection(
          StatsChartId.ageBands,
          SectionBlock(
            title: '年龄分布',
            englishTitle: 'Age Bands · Bars',
            child: ageBucketItems.isEmpty
                ? _EmptyChartHint(colors: colors)
                : _NamedBars(items: ageBucketItems),
          ),
        );
        addSection(
          StatsChartId.ageRoster,
          SectionBlock(
            title: '年龄名册',
            englishTitle: 'Age Roster · List',
            child: pets.isEmpty
                ? _EmptyChartHint(colors: colors)
                : _AgeRoster(items: ageRoster),
          ),
        );
        addSection(
          StatsChartId.weight,
          SectionBlock(
            title: '体重走势',
            englishTitle: weightPet == null
                ? 'Weight · Line'
                : 'Weight · $weightPet · Line',
            child: SizedBox(
              height: 200,
              child: weightSpots.length < 2
                  ? _EmptyChartHint(
                      colors: colors,
                      message: '区间内至少需要 2 条体重记录',
                    )
                  : _WeightLineChart(spots: weightSpots),
            ),
          ),
        );
      case StatsCategory.ledger:
        addSection(
          StatsChartId.expenseTrend,
          SectionBlock(
            title: '花销趋势',
            englishTitle:
                'Spend Trend · ${range.label} · ¥${_fmtMoney(expenseTotal)}',
            child: SizedBox(
              height: 200,
              child: expenseTotal <= 0
                  ? _EmptyChartHint(colors: colors)
                  : _DailyAmountLineChart(days: expenseDailyList),
            ),
          ),
        );
        addSection(
          StatsChartId.expenseMix,
          SectionBlock(
            title: '花销构成',
            englishTitle: 'Spend Mix · Pie',
            child: SizedBox(
              height: 200,
              child: expenseCatList.isEmpty
                  ? _EmptyChartHint(colors: colors)
                  : _AmountPieChart(items: expenseCatList),
            ),
          ),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }

  static String _fmtMoney(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.value, required this.onChanged});

  final StatsCategory value;
  final ValueChanged<StatsCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        border: Border.all(color: colors.borderRule),
        borderRadius: BorderRadius.circular(4),
        color: colors.surface,
      ),
      child: Row(
        children: [
          for (final c in StatsCategory.values)
            Expanded(
              child: InkWell(
                onTap: () => onChanged(c),
                borderRadius: BorderRadius.circular(2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: value == c
                        ? colors.accentClass.withValues(alpha: 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(
                      color: value == c
                          ? colors.accentClass.withValues(alpha: 0.55)
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        c.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              value == c ? FontWeight.w700 : FontWeight.w500,
                          color: value == c
                              ? colors.accentClass
                              : colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        c.english,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 9,
                          letterSpacing: 0.4,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartTypeDivider extends StatelessWidget {
  const _ChartTypeDivider({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Divider(height: 1, color: colors.borderRule)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '·',
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
          ),
          Expanded(child: Divider(height: 1, color: colors.borderRule)),
        ],
      ),
    );
  }
}

class _RangeChips extends StatelessWidget {
  const _RangeChips({required this.value, required this.onChanged});

  final StatsRange value;
  final ValueChanged<StatsRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        for (final r in StatsRange.values) ...[
          if (r != StatsRange.values.first) const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: () => onChanged(r),
              style: OutlinedButton.styleFrom(
                backgroundColor: value == r
                    ? colors.accentClass.withValues(alpha: 0.12)
                    : null,
                side: BorderSide(
                  color: value == r ? colors.accentClass : colors.borderRule,
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: Text(
                r.label,
                style: TextStyle(
                  color: value == r ? colors.accentClass : colors.textPrimary,
                  fontWeight: value == r ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.unit,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final String unit;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        border: Border.all(color: colors.borderRule),
        borderRadius: BorderRadius.circular(4),
        color: colors.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: emphasize ? colors.accentSeal : colors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unit,
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyChartHint extends StatelessWidget {
  const _EmptyChartHint({required this.colors, this.message});

  final AppColors colors;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
        child: Text(
          message ?? '暂无足够数据',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted),
        ),
      ),
    );
  }
}

class _DailyCountLineChart extends StatelessWidget {
  const _DailyCountLineChart({required this.days});

  final List<MapEntry<DateTime, int>> days;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final spots = [
      for (var i = 0; i < days.length; i++)
        FlSpot(i.toDouble(), days[i].value.toDouble()),
    ];
    final maxY =
        math.max(1, days.map((e) => e.value).fold(0, math.max)).toDouble();
    final step = days.length <= 7 ? 1 : (days.length / 5).ceil();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY + 1,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colors.borderRule.withValues(alpha: 0.6),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border(
            bottom: BorderSide(color: colors.borderRule),
            left: BorderSide(color: colors.borderRule),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (v, _) {
                if (v != v.roundToDouble()) return const SizedBox.shrink();
                return Text(
                  v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: colors.textMuted),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= days.length) return const SizedBox.shrink();
                if (i % step != 0 && i != days.length - 1) {
                  return const SizedBox.shrink();
                }
                return Text(
                  DateFormat('M/d').format(days[i].key),
                  style: TextStyle(fontSize: 10, color: colors.textMuted),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touched) => [
              for (final t in touched)
                LineTooltipItem(
                  '${DateFormat('M/d').format(days[t.x.toInt()].key)}\n${t.y.toInt()} 笔',
                  TextStyle(color: colors.textOnHeader, fontSize: 12),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.28,
            color: colors.accentClass,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: days.length <= 14,
              getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                radius: 3,
                color: colors.accentClass,
                strokeWidth: 1,
                strokeColor: colors.surface,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: colors.accentClass.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyAmountLineChart extends StatelessWidget {
  const _DailyAmountLineChart({required this.days});

  final List<MapEntry<DateTime, double>> days;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final spots = [
      for (var i = 0; i < days.length; i++)
        FlSpot(i.toDouble(), days[i].value),
    ];
    final maxY = math.max(
      1.0,
      days.map((e) => e.value).fold<double>(0, math.max),
    );
    final step = days.length <= 7 ? 1 : (days.length / 5).ceil();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY * 1.15,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colors.borderRule.withValues(alpha: 0.6),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border(
            bottom: BorderSide(color: colors.borderRule),
            left: BorderSide(color: colors.borderRule),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, _) => Text(
                v >= 100 ? v.toInt().toString() : v.toStringAsFixed(0),
                style: TextStyle(fontSize: 10, color: colors.textMuted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= days.length) return const SizedBox.shrink();
                if (i % step != 0 && i != days.length - 1) {
                  return const SizedBox.shrink();
                }
                return Text(
                  DateFormat('M/d').format(days[i].key),
                  style: TextStyle(fontSize: 10, color: colors.textMuted),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touched) => [
              for (final t in touched)
                LineTooltipItem(
                  '${DateFormat('M/d').format(days[t.x.toInt()].key)}\n¥${t.y == t.y.roundToDouble() ? t.y.toInt() : t.y.toStringAsFixed(2)}',
                  TextStyle(color: colors.textOnHeader, fontSize: 12),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.28,
            color: colors.accentSeal,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: days.length <= 14,
              getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                radius: 3,
                color: colors.accentSeal,
                strokeWidth: 1,
                strokeColor: colors.surface,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: colors.accentSeal.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypePieChart extends StatelessWidget {
  const _TypePieChart({required this.items});

  final List<({String name, int count})> items;

  static const _palette = [
    Color(0xFF2F5D50),
    Color(0xFFA33B2B),
    Color(0xFFB07D2A),
    Color(0xFF4A8A78),
    Color(0xFF7A736C),
    Color(0xFF3D5A80),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = items.fold<int>(0, (s, e) => s + e.count);
    final top = items.take(5).toList();

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                for (var i = 0; i < top.length; i++)
                  PieChartSectionData(
                    value: top[i].count.toDouble(),
                    color: _palette[i % _palette.length],
                    radius: 40,
                    title: top[i].count > 0
                        ? '${(top[i].count * 100 / total).round()}%'
                        : '',
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < top.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        color: _palette[i % _palette.length],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${top[i].name} · ${top[i].count}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountPieChart extends StatelessWidget {
  const _AmountPieChart({required this.items});

  final List<({String name, double amount})> items;

  static const _palette = _TypePieChart._palette;

  String _fmt(double v) {
    if (v == v.roundToDouble()) return '¥${v.toInt()}';
    return '¥${v.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = items.fold<double>(0, (s, e) => s + e.amount);
    final top = items.take(5).toList();
    if (total <= 0) {
      return _EmptyChartHint(colors: colors);
    }

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                for (var i = 0; i < top.length; i++)
                  PieChartSectionData(
                    value: top[i].amount,
                    color: _palette[i % _palette.length],
                    radius: 40,
                    title: '${(top[i].amount * 100 / total).round()}%',
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < top.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        color: _palette[i % _palette.length],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${top[i].name} · ${_fmt(top[i].amount)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NamedBars extends StatelessWidget {
  const _NamedBars({required this.items});

  final List<({String name, int count})> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final maxCount = items.map((e) => e.count).fold(1, math.max);

    return Column(
      children: [
        for (final item in items) ...[
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  item.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.textPrimary, fontSize: 13),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: item.count / maxCount,
                    minHeight: 10,
                    backgroundColor: colors.borderRule.withValues(alpha: 0.35),
                    color: colors.accentClass,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 28,
                child: Text(
                  '${item.count}',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 12,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _AgeRoster extends StatelessWidget {
  const _AgeRoster({required this.items});

  final List<({Pet pet, String ageLabel, int? months})> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      children: [
        for (final item in items) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.pet.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  item.ageLabel,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 12,
                    color: item.months == null
                        ? colors.textMuted
                        : colors.accentClass,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.borderRule.withValues(alpha: 0.55)),
        ],
      ],
    );
  }
}

class _WeightLineChart extends StatelessWidget {
  const _WeightLineChart({required this.spots});

  final List<FlSpot> spots;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ys = spots.map((s) => s.y);
    final minY = ys.reduce(math.min);
    final maxY = ys.reduce(math.max);
    final pad = math.max(1.0, (maxY - minY) * 0.15);

    return LineChart(
      LineChartData(
        minY: minY - pad,
        maxY: maxY + pad,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colors.borderRule.withValues(alpha: 0.6),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border(
            bottom: BorderSide(color: colors.borderRule),
            left: BorderSide(color: colors.borderRule),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (v, _) => Text(
                v.toStringAsFixed(v >= 100 ? 0 : 1),
                style: TextStyle(fontSize: 10, color: colors.textMuted),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: colors.accentSeal,
            barWidth: 2.5,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: colors.accentSeal.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}
