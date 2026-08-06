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
        StatsChartId.weight => '各宠物体重折线（≥2 条记录）',
        StatsChartId.expenseTrend => '按日花销折线图',
        StatsChartId.expenseMix => '区间内账本分类占比与合计',
      };
}

/// 存储「隐藏」的图表 id：缺省 / 空字符串 → 全部开启；新图表也默认显示
abstract final class StatsChartPrefs {
  static final allCodes = {
    for (final id in StatsChartId.values) id.code,
  };

  /// [raw] 为隐藏 id 的 JSON 数组；空 → 全部显示
  static Set<String> resolveVisible(String raw) {
    final hidden = _parseHidden(raw);
    return {...allCodes}.difference(hidden);
  }

  static Set<String> _parseHidden(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return {};
    try {
      final decoded = jsonDecode(t);
      if (decoded is List) {
        return decoded.map((e) => '$e').toSet().intersection(allCodes);
      }
    } catch (_) {}
    return {};
  }

  static String encodeHidden(Set<String> visible) {
    final hidden = [
      for (final id in StatsChartId.values)
        if (!visible.contains(id.code)) id.code,
    ];
    return jsonEncode(hidden);
  }

  static bool isVisible(Set<String> enabled, StatsChartId id) =>
      enabled.contains(id.code);
}

final statsCategoryProvider =
    StateProvider<StatsCategory>((ref) => StatsCategory.pets);

final statsVisibleChartsProvider = StreamProvider<Set<String>>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watch(AppConstants.settingStatsHiddenCharts, fallback: '')
      .map(StatsChartPrefs.resolveVisible);
});
