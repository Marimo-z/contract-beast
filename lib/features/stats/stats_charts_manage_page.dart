import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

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
          AppConstants.settingStatsHiddenCharts,
          StatsChartPrefs.encodeHidden(enabled),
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
            subtitle: '默认全部开启；关掉的不会出现在统计页',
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
                    for (final cat in StatsCategory.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 4),
                        child: Row(
                          children: [
                            Text(
                              cat.label,
                              style: GoogleFonts.libreBaskerville(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              cat.english,
                              style: GoogleFonts.ibmPlexMono(
                                fontSize: 10,
                                letterSpacing: 0.6,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Divider(
                                height: 1,
                                color: colors.borderRule,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final id in cat.charts)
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
                      const SizedBox(height: 8),
                    ],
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
