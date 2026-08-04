import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/section_block.dart';
import 'theme_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final themeMode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;
    final currentCode =
        themeMode == ThemeMode.dark ? ThemeModeDict.dark : ThemeModeDict.light;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const FileHeaderBar(
            itemCode: 'SITE-SETTINGS',
            title: '我的',
            subtitle: '主题 · 单位 · 备份（后续完善）',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              children: [
                SectionBlock(
                  title: '主题',
                  englishTitle: 'Theme Mode',
                  child: Column(
                    children: [
                      for (final item in ThemeModeDict.items)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.label),
                          trailing: Icon(
                            currentCode == item.code
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: currentCode == item.code
                                ? colors.accentClass
                                : colors.textMuted,
                          ),
                          onTap: () {
                            ref.read(themeControllerProvider).setMode(
                                  item.code == ThemeModeDict.dark
                                      ? ThemeMode.dark
                                      : ThemeMode.light,
                                );
                          },
                        ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '关于',
                  englishTitle: 'About',
                  child: Text(
                    '${AppConstants.appName}\n本地优先 · 离线可用 · 无账号\n复古档案 / SCP 文档风格',
                    style: TextStyle(
                      color: colors.textMuted,
                      height: 1.5,
                    ),
                  ),
                ),
                Text(
                  '导入导出与自定义事件类型将在下一阶段接入。',
                  style: TextStyle(color: colors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
