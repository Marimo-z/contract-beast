import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/header_outline_button.dart';
import 'stats_chart_prefs.dart';

class StatsChartsManagePage extends ConsumerWidget {
  const StatsChartsManagePage({super.key});

  Future<void> _persist(WidgetRef ref, Set<String> enabled) async {
    await ref.read(settingsRepositoryProvider).set(
          AppConstants.settingStatsVisibleCharts,
          StatsChartPrefs.encode(enabled),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final async = ref.watch(statsVisibleChartsProvider);

    return Scaffold(
      body: Column(
        children: [
          FileHeaderBar(
            itemCode: 'STATS-CHARTS',
            title: '图表显示',
            subtitle: '勾选要在统计页展示的区块',
            stamp: HeaderOutlineButton(
              label: '全部显示',
              onPressed: () async {
                await _persist(ref, {...StatsChartPrefs.allCodes});
                if (context.mounted) showAppSnack(context, '已全部显示');
              },
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (visible) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    for (final id in StatsChartId.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                            side: BorderSide(color: colors.borderRule),
                          ),
                          child: SwitchListTile(
                            title: Text(id.label),
                            subtitle: Text(
                              id.subtitle,
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            value: visible.contains(id.code),
                            onChanged: (on) async {
                              final next = {...visible};
                              if (on) {
                                next.add(id.code);
                              } else {
                                next.remove(id.code);
                              }
                              await _persist(ref, next);
                            },
                          ),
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
