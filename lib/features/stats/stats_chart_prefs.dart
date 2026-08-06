import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/providers.dart';

/// 统计页可开关的区块
enum StatsChartId {
  kpi,
  trend,
  typeMix,
  speciesMix,
  ageBands,
  ageRoster,
  weight,
  expenseMix,
}

extension StatsChartIdX on StatsChartId {
  String get code => name;

  String get label => switch (this) {
        StatsChartId.kpi => '概览指标',
        StatsChartId.trend => '记录趋势',
        StatsChartId.typeMix => '事件类型分布',
        StatsChartId.speciesMix => '物种构成',
        StatsChartId.ageBands => '年龄分布',
        StatsChartId.ageRoster => '年龄名册',
        StatsChartId.weight => '体重走势',
        StatsChartId.expenseMix => '花销构成',
      };

  String get subtitle => switch (this) {
        StatsChartId.kpi => '存活 / 记录笔数 / 待办到期',
        StatsChartId.trend => '按日活动柱状图',
        StatsChartId.typeMix => '事件类型占比',
        StatsChartId.speciesMix => '存活对象物种占比',
        StatsChartId.ageBands => '年龄分桶',
        StatsChartId.ageRoster => '各宠物年龄列表',
        StatsChartId.weight => '体重折线（数据足够时显示）',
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
        return decoded
            .map((e) => '$e')
            .toSet()
            .intersection(allCodes);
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

final statsVisibleChartsProvider = StreamProvider<Set<String>>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watch(AppConstants.settingStatsVisibleCharts, fallback: '')
      .map(StatsChartPrefs.resolve);
});
