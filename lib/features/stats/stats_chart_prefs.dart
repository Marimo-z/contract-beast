import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/providers.dart';

/// 统计页顶部分类（顺序：档案 / 记录 / 花销）
enum StatsCategory {
  pets,
  activity,
  ledger,
}

extension StatsCategoryX on StatsCategory {
  String get label => switch (this) {
        StatsCategory.pets => '档案',
        StatsCategory.activity => '记录',
        StatsCategory.ledger => '花销',
      };

  String get english => switch (this) {
        StatsCategory.pets => 'Objects',
        StatsCategory.activity => 'Activity',
        StatsCategory.ledger => 'Ledger',
      };

  /// 该分类下的图表（顺序即展示顺序）
  List<StatsChartId> get charts => switch (this) {
        StatsCategory.pets => const [
            StatsChartId.speciesMix,
            StatsChartId.ageBands,
            StatsChartId.ageRoster,
            StatsChartId.weight,
          ],
        StatsCategory.activity => const [
            StatsChartId.trend,
            StatsChartId.typeMix,
          ],
        StatsCategory.ledger => const [
            StatsChartId.expenseTrend,
            StatsChartId.expenseMix,
          ],
      };
}

/// 统计页可开关的区块
enum StatsChartId {
  trend,
  typeMix,
  speciesMix,
  ageBands,
  ageRoster,
  weight,
  expenseTrend,
  expenseMix,
}

extension StatsChartIdX on StatsChartId {
  String get code => name;

  StatsCategory get category => StatsCategory.values.firstWhere(
        (c) => c.charts.contains(this),
      );

  String get label => switch (this) {
        StatsChartId.trend => '记录趋势',
        StatsChartId.typeMix => '事件类型分布',
        StatsChartId.speciesMix => '物种构成',
        StatsChartId.ageBands => '年龄分布',
        StatsChartId.ageRoster => '年龄名册',
        StatsChartId.weight => '体重走势',
        StatsChartId.expenseTrend => '花销趋势',
        StatsChartId.expenseMix => '花销构成',
      };

  String get subtitle => switch (this) {
        StatsChartId.trend => '按日活动折线图',
        StatsChartId.typeMix => '事件类型占比',
        StatsChartId.speciesMix => '存活对象物种占比',
        StatsChartId.ageBands => '年龄分桶',
        StatsChartId.ageRoster => '各宠物年龄列表',
        StatsChartId.weight => '体重折线（数据足够时显示）',
        StatsChartId.expenseTrend => '按日花销折线图',
        StatsChartId.expenseMix => '区间内账本分类占比与合计',
      };
}

abstract final class StatsChartPrefs {
  static final allCodes = {
    for (final id in StatsChartId.values) id.code,
  };

  /// 缺省（空字符串）→ 全部显示；`[]` → 全部隐藏；其它 JSON 列表 → 已勾选的
  static Set<String> resolve(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return {...allCodes};
    try {
      final decoded = jsonDecode(t);
      if (decoded is List) {
        final parsed = decoded.map((e) => '$e').toSet().intersection(allCodes);
        // 旧备份无 expenseTrend 时，若开了花销构成则默认开趋势
        if (!raw.contains('expenseTrend') &&
            parsed.contains(StatsChartId.expenseMix.code)) {
          parsed.add(StatsChartId.expenseTrend.code);
        }
        // 已移除的「概览指标」从旧配置中自然丢弃（intersection）
        return parsed;
      }
    } catch (_) {}
    return {...allCodes};
  }

  static String encode(Set<String> enabled) {
    final ordered = [
      for (final id in StatsChartId.values)
        if (enabled.contains(id.code)) id.code,
    ];
    return jsonEncode(ordered);
  }

  static bool isVisible(Set<String> enabled, StatsChartId id) =>
      enabled.contains(id.code);
}

final statsCategoryProvider =
    StateProvider<StatsCategory>((ref) => StatsCategory.pets);

final statsVisibleChartsProvider = StreamProvider<Set<String>>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watch(AppConstants.settingStatsVisibleCharts, fallback: '')
      .map(StatsChartPrefs.resolve);
});
