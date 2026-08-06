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
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import '../../shared/widgets/section_block.dart';
import '../settings/species_page.dart';
import 'stats_chart_prefs.dart';

enum StatsRange { week, month, year, history }

extension on StatsRange {
  String get label => switch (this) {
        StatsRange.week => '周',
        StatsRange.month => '月',
        StatsRange.year => '年',
        StatsRange.history => '历史',
      };

  /// 固定天数区间；历史为 null（按数据最早日算）
  int? get fixedDays => switch (this) {
        StatsRange.week => 7,
        StatsRange.month => 30,
        StatsRange.year => 365,
        StatsRange.history => null,
      };
}

final statsRangeProvider = StateProvider<StatsRange>((ref) => StatsRange.month);

final _petsProvider = StreamProvider<List<Pet>>((ref) {
  return ref.watch(petRepositoryProvider).watchPets();
});

final _eventsProvider = StreamProvider<List<EventWithMeta>>((ref) {
  return ref.watch(eventRepositoryProvider).watchTimeline();
});

final _expensesProvider = StreamProvider<List<ExpenseWithPet>>((ref) {
  return ref.watch(expenseRepositoryProvider).watchAll();
});

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _rangeFrom({
    required StatsRange range,
    required DateTime today,
    required List<EventWithMeta> events,
    required List<ExpenseWithPet> expenses,
  }) {
    final fixed = range.fixedDays;
    if (fixed != null) {
      return today.subtract(Duration(days: fixed - 1));
    }
    DateTime? earliest;
    for (final e in events) {
      final d = _day(e.event.occurredAt);
      if (earliest == null || d.isBefore(earliest)) earliest = d;
    }
    for (final e in expenses) {
      final d = _day(e.expense.occurredAt);
      if (earliest == null || d.isBefore(earliest)) earliest = d;
    }
    return earliest ?? today;
  }

  /// 统一成克，便于多宠对比
  static double? _weightGrams(String payloadJson) {
    try {
      final map = jsonDecode(payloadJson) as Map<String, dynamic>;
      final v = map['value'];
      final num? n = v is num ? v : num.tryParse('$v');
      if (n == null) return null;
      final unit = map['unit']?.toString() ?? 'g';
      return unit == 'kg' ? n.toDouble() * 1000 : n.toDouble();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final range = ref.watch(statsRangeProvider);
    final category = ref.watch(statsCategoryProvider);
    final petsAsync = ref.watch(_petsProvider);
    final eventsAsync = ref.watch(_eventsProvider);
    final expensesAsync = ref.watch(_expensesProvider);
    final visibleCharts =
        ref.watch(statsVisibleChartsProvider).valueOrNull ??
            {...StatsChartPrefs.allCodes};
    final speciesMap = {
      for (final s in ref.watch(speciesListProvider).valueOrNull ?? const [])
        s.code: s.name,
    };

    final today = _day(DateTime.now());
    final eventsPreview = eventsAsync.valueOrNull ?? const <EventWithMeta>[];
    final expensesPreview =
        expensesAsync.valueOrNull ?? const <ExpenseWithPet>[];
    final from = _rangeFrom(
      range: range,
      today: today,
      events: eventsPreview,
      expenses: expensesPreview,
    );
    final spanDays = today.difference(from).inDays + 1;

    return Scaffold(
      body: petsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (pets) {
          final events = eventsAsync.valueOrNull ?? const <EventWithMeta>[];
          final expenses =
              expensesAsync.valueOrNull ?? const <ExpenseWithPet>[];

          final inRange = events.where((e) {
            final d = _day(e.event.occurredAt);
            return !d.isBefore(from) && !d.isAfter(today);
          }).toList();

          // 趋势：周/月按日；年按周；历史按月（避免点过密）
          final trendBuckets = _buildCountBuckets(
            range: range,
            from: from,
            today: today,
            events: inRange,
          );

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

          // 体重：按 petId；落在当前区间内；≥2 点才画线；单位统一克
          final weightByPetId = <int, List<EventWithMeta>>{};
          final weightPetNames = <int, String>{};
          for (final e in inRange.where(
            (x) => x.eventType.code == EventTypeDict.weight,
          )) {
            weightPetNames[e.pet.id] = e.pet.name;
            weightByPetId.putIfAbsent(e.pet.id, () => []).add(e);
          }
          final weightSeries = <({String name, List<FlSpot> spots})>[];
          for (final entry in weightByPetId.entries) {
            final list = [...entry.value]
              ..sort(
                (a, b) => a.event.occurredAt.compareTo(b.event.occurredAt),
              );
            final spots = <FlSpot>[];
            for (final e in list) {
              final grams = _weightGrams(e.event.payloadJson);
              if (grams == null) continue;
              final x =
                  _day(e.event.occurredAt).difference(from).inDays.toDouble();
              spots.add(FlSpot(x, grams));
            }
            if (spots.length >= 2) {
              weightSeries.add((
                name: weightPetNames[entry.key] ?? '宠物',
                spots: spots,
              ));
            }
          }
          weightSeries.sort((a, b) => a.name.compareTo(b.name));

          final expensesInRange = expenses.where((e) {
            final d = _day(e.expense.occurredAt);
            return !d.isBefore(from) && !d.isAfter(today);
          }).toList();
          final expenseTotal = expensesInRange.fold<double>(
            0,
            (s, e) => s + e.expense.amount,
          );
          final expenseTrendBuckets = _buildAmountBuckets(
            range: range,
            from: from,
            today: today,
            expenses: expensesInRange,
          );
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

          return Column(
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
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
                        trendBuckets: trendBuckets,
                        typeList: typeList,
                        speciesList: speciesList,
                        ageBucketItems: ageBucketItems,
                        ageRoster: ageRoster,
                        weightSeries: weightSeries,
                        rangeDays: spanDays,
                        rangeFrom: from,
                        expenseTotal: expenseTotal,
                        expenseTrendBuckets: expenseTrendBuckets,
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

  List<({DateTime labelAt, double x, int count})> _buildCountBuckets({
    required StatsRange range,
    required DateTime from,
    required DateTime today,
    required List<EventWithMeta> events,
  }) {
    if (range == StatsRange.week || range == StatsRange.month) {
      final days = today.difference(from).inDays + 1;
      final map = <DateTime, int>{
        for (var i = 0; i < days; i++) from.add(Duration(days: i)): 0,
      };
      for (final e in events) {
        final d = _day(e.event.occurredAt);
        map[d] = (map[d] ?? 0) + 1;
      }
      final keys = map.keys.toList()..sort();
      return [
        for (var i = 0; i < keys.length; i++)
          (labelAt: keys[i], x: i.toDouble(), count: map[keys[i]]!),
      ];
    }

    if (range == StatsRange.year) {
      // 按周：从 from 起每 7 天一桶
      final buckets = <DateTime, int>{};
      var cursor = from;
      while (!cursor.isAfter(today)) {
        buckets[cursor] = 0;
        cursor = cursor.add(const Duration(days: 7));
      }
      for (final e in events) {
        final d = _day(e.event.occurredAt);
        final weekIndex = d.difference(from).inDays ~/ 7;
        final key = from.add(Duration(days: weekIndex * 7));
        buckets[key] = (buckets[key] ?? 0) + 1;
      }
      final keys = buckets.keys.toList()..sort();
      return [
        for (var i = 0; i < keys.length; i++)
          (labelAt: keys[i], x: i.toDouble(), count: buckets[keys[i]]!),
      ];
    }

    // 历史：按月
    final buckets = <DateTime, int>{};
    var cursor = DateTime(from.year, from.month);
    final end = DateTime(today.year, today.month);
    while (!cursor.isAfter(end)) {
      buckets[cursor] = 0;
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    for (final e in events) {
      final d = _day(e.event.occurredAt);
      final key = DateTime(d.year, d.month);
      buckets[key] = (buckets[key] ?? 0) + 1;
    }
    final keys = buckets.keys.toList()..sort();
    return [
      for (var i = 0; i < keys.length; i++)
        (labelAt: keys[i], x: i.toDouble(), count: buckets[keys[i]]!),
    ];
  }

  List<({DateTime labelAt, double x, double amount})> _buildAmountBuckets({
    required StatsRange range,
    required DateTime from,
    required DateTime today,
    required List<ExpenseWithPet> expenses,
  }) {
    if (range == StatsRange.week || range == StatsRange.month) {
      final days = today.difference(from).inDays + 1;
      final map = <DateTime, double>{
        for (var i = 0; i < days; i++) from.add(Duration(days: i)): 0,
      };
      for (final e in expenses) {
        final d = _day(e.expense.occurredAt);
        map[d] = (map[d] ?? 0) + e.expense.amount;
      }
      final keys = map.keys.toList()..sort();
      return [
        for (var i = 0; i < keys.length; i++)
          (labelAt: keys[i], x: i.toDouble(), amount: map[keys[i]]!),
      ];
    }

    if (range == StatsRange.year) {
      final buckets = <DateTime, double>{};
      var cursor = from;
      while (!cursor.isAfter(today)) {
        buckets[cursor] = 0;
        cursor = cursor.add(const Duration(days: 7));
      }
      for (final e in expenses) {
        final d = _day(e.expense.occurredAt);
        final weekIndex = d.difference(from).inDays ~/ 7;
        final key = from.add(Duration(days: weekIndex * 7));
        buckets[key] = (buckets[key] ?? 0) + e.expense.amount;
      }
      final keys = buckets.keys.toList()..sort();
      return [
        for (var i = 0; i < keys.length; i++)
          (labelAt: keys[i], x: i.toDouble(), amount: buckets[keys[i]]!),
      ];
    }

    final buckets = <DateTime, double>{};
    var cursor = DateTime(from.year, from.month);
    final end = DateTime(today.year, today.month);
    while (!cursor.isAfter(end)) {
      buckets[cursor] = 0;
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    for (final e in expenses) {
      final d = _day(e.expense.occurredAt);
      final key = DateTime(d.year, d.month);
      buckets[key] = (buckets[key] ?? 0) + e.expense.amount;
    }
    final keys = buckets.keys.toList()..sort();
    return [
      for (var i = 0; i < keys.length; i++)
        (labelAt: keys[i], x: i.toDouble(), amount: buckets[keys[i]]!),
    ];
  }

  Widget _buildCategoryContent({
    required StatsCategory category,
    required AppColors colors,
    required StatsRange range,
    required bool Function(StatsChartId) vis,
    required List<Pet> pets,
    required int inRangeCount,
    required List<({DateTime labelAt, double x, int count})> trendBuckets,
    required List<({String name, int count})> typeList,
    required List<({String name, int count})> speciesList,
    required List<({String name, int count})> ageBucketItems,
    required List<({Pet pet, String ageLabel, int? months})> ageRoster,
    required List<({String name, List<FlSpot> spots})> weightSeries,
    required int rangeDays,
    required DateTime rangeFrom,
    required double expenseTotal,
    required List<({DateTime labelAt, double x, double amount})>
        expenseTrendBuckets,
    required List<({String name, double amount})> expenseCatList,
  }) {
    final sections = <Widget>[];

    void addSection(StatsChartId id, Widget child) {
      if (!vis(id)) return;
      sections.add(child);
    }

    switch (category) {
      case StatsCategory.activity:
        addSection(
          StatsChartId.trend,
          SectionBlock(
            title: '记录趋势',
            englishTitle: 'Activity Trend · ${range.label}',
            child: SizedBox(
              height: 200,
              child: inRangeCount == 0
                  ? _EmptyChartHint(colors: colors)
                  : _BucketCountLineChart(
                      buckets: trendBuckets,
                      range: range,
                    ),
            ),
          ),
        );
        addSection(
          StatsChartId.typeMix,
          SectionBlock(
            title: '事件类型分布',
            englishTitle: 'Type Mix · ${range.label}',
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
            englishTitle: weightSeries.isEmpty
                ? 'Weight · ${range.label}'
                : 'Weight · ${weightSeries.length} pets · ${range.label}',
            child: weightSeries.isEmpty
                ? _EmptyChartHint(
                    colors: colors,
                    message: '当前区间内至少一只宠物需要 2 条体重记录',
                  )
                : _WeightMultiLineChart(
                    series: weightSeries,
                    rangeDays: rangeDays,
                    rangeFrom: rangeFrom,
                  ),
          ),
        );
      case StatsCategory.ledger:
        addSection(
          StatsChartId.expenseTrend,
          SectionBlock(
            title: '花销趋势',
            englishTitle:
                'Spend · ${range.label} · ¥${_fmtMoney(expenseTotal)}',
            child: SizedBox(
              height: 200,
              child: expenseTotal <= 0
                  ? _EmptyChartHint(colors: colors)
                  : _BucketAmountLineChart(
                      buckets: expenseTrendBuckets,
                      range: range,
                    ),
            ),
          ),
        );
        addSection(
          StatsChartId.expenseMix,
          SectionBlock(
            title: '花销构成',
            englishTitle: 'Spend Mix · ${range.label}',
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

class _BucketCountLineChart extends StatelessWidget {
  const _BucketCountLineChart({required this.buckets, required this.range});

  final List<({DateTime labelAt, double x, int count})> buckets;
  final StatsRange range;

  String _fmt(DateTime d) => switch (range) {
        StatsRange.history => DateFormat('yy/M').format(d),
        StatsRange.year => DateFormat('M/d').format(d),
        _ => DateFormat('M/d').format(d),
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final spots = [for (final b in buckets) FlSpot(b.x, b.count.toDouble())];
    final maxY =
        math.max(1, buckets.map((e) => e.count).fold(0, math.max)).toDouble();
    final step = buckets.length <= 7 ? 1 : (buckets.length / 5).ceil();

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
                if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                if (i % step != 0 && i != buckets.length - 1) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _fmt(buckets[i].labelAt),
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
                  '${_fmt(buckets[t.x.toInt()].labelAt)}\n${t.y.toInt()} 笔',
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
              show: buckets.length <= 14,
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

class _BucketAmountLineChart extends StatelessWidget {
  const _BucketAmountLineChart({required this.buckets, required this.range});

  final List<({DateTime labelAt, double x, double amount})> buckets;
  final StatsRange range;

  String _fmt(DateTime d) => switch (range) {
        StatsRange.history => DateFormat('yy/M').format(d),
        StatsRange.year => DateFormat('M/d').format(d),
        _ => DateFormat('M/d').format(d),
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final spots = [for (final b in buckets) FlSpot(b.x, b.amount)];
    final maxY = math.max(
      1.0,
      buckets.map((e) => e.amount).fold<double>(0, math.max),
    );
    final step = buckets.length <= 7 ? 1 : (buckets.length / 5).ceil();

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
                if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                if (i % step != 0 && i != buckets.length - 1) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _fmt(buckets[i].labelAt),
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
                  '${_fmt(buckets[t.x.toInt()].labelAt)}\n¥${t.y == t.y.roundToDouble() ? t.y.toInt() : t.y.toStringAsFixed(2)}',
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
              show: buckets.length <= 14,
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

class _WeightMultiLineChart extends StatelessWidget {
  const _WeightMultiLineChart({
    required this.series,
    required this.rangeDays,
    required this.rangeFrom,
  });

  final List<({String name, List<FlSpot> spots})> series;
  final int rangeDays;
  final DateTime rangeFrom;

  static const _palette = [
    Color(0xFF2F5D50),
    Color(0xFFA33B2B),
    Color(0xFFB07D2A),
    Color(0xFF4A8A78),
    Color(0xFF3D5A80),
    Color(0xFF7A736C),
    Color(0xFF6B4F71),
    Color(0xFF4A6741),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final allY = [
      for (final s in series)
        for (final p in s.spots) p.y,
    ];
    final minY = allY.reduce(math.min);
    final maxY = allY.reduce(math.max);
    final pad = math.max(1.0, (maxY - minY) * 0.15);
    final maxX = math.max(1, rangeDays - 1).toDouble();
    final xStep = rangeDays <= 7 ? 1 : (rangeDays / 5).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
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
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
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
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: 1,
                    getTitlesWidget: (v, _) {
                      final i = v.round();
                      if (i < 0 || i >= rangeDays) {
                        return const SizedBox.shrink();
                      }
                      if (i % xStep != 0 && i != rangeDays - 1) {
                        return const SizedBox.shrink();
                      }
                      final day = rangeFrom.add(Duration(days: i));
                      final fmt = rangeDays > 180 ? 'yy/M' : 'M/d';
                      return Text(
                        DateFormat(fmt).format(day),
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
                        '${series[t.barIndex].name}\n'
                        '${DateFormat(rangeDays > 180 ? 'yy/M/d' : 'M/d').format(rangeFrom.add(Duration(days: t.x.round())))}\n'
                        '${t.y.toStringAsFixed(t.y >= 100 ? 0 : 1)} g',
                        TextStyle(
                          color: colors.textOnHeader,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                for (var i = 0; i < series.length; i++)
                  LineChartBarData(
                    spots: series[i].spots,
                    isCurved: true,
                    curveSmoothness: 0.25,
                    color: _palette[i % _palette.length],
                    barWidth: 2.2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: series[i].spots.length <= 12,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(
                        radius: 2.5,
                        color: _palette[i % _palette.length],
                        strokeWidth: 1,
                        strokeColor: colors.surface,
                      ),
                    ),
                    belowBarData: BarAreaData(show: false),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (var i = 0; i < series.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    color: _palette[i % _palette.length],
                  ),
                  const SizedBox(width: 6),
                  Text(
                    series[i].name,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
