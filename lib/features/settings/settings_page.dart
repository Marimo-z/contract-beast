import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/section_block.dart';
import 'theme_controller.dart';

final weightUnitProvider = StreamProvider<String>((ref) {
  return ref.watch(settingsRepositoryProvider).watch(
        AppConstants.settingWeightUnit,
        fallback: 'g',
      );
});

final dateFormatProvider = StreamProvider<String>((ref) {
  return ref.watch(settingsRepositoryProvider).watch(
        AppConstants.settingDateFormat,
        fallback: 'yyyy-MM-dd',
      );
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      final file = await ref.read(backupRepositoryProvider).exportToFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: '契约兽数据备份',
          text: '契约兽本地备份 JSON',
        ),
      );
      if (context.mounted) {
        showAppSnack(context, '已导出：${file.path}');
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, '导出失败：$e');
      }
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirm(
      context,
      title: '导入备份',
      message: '将按 id 合并（upsert）物种、宠物、事件类型、事件与设置。确认继续？',
      confirmLabel: '选择文件',
    );
    if (!confirmed) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return;
    final path = file.path;
    if (path == null) {
      if (context.mounted) {
        showAppSnack(context, '无法读取所选文件路径');
      }
      return;
    }

    try {
      final summary = await ref
          .read(backupRepositoryProvider)
          .importFromFile(File(path));
      if (context.mounted) {
        showAppSnack(
          context,
          '导入完成：物种 ${summary.species} / 宠物 ${summary.pets} / 类型 ${summary.eventTypes} / 事件 ${summary.events} / 待办 ${summary.reminders} / 设置 ${summary.settings}',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, '导入失败：$e');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final themeMode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;
    final currentTheme =
        themeMode == ThemeMode.dark ? ThemeModeDict.dark : ThemeModeDict.light;
    final weightUnit = ref.watch(weightUnitProvider).valueOrNull ?? 'g';
    final dateFormat =
        ref.watch(dateFormatProvider).valueOrNull ?? 'yyyy-MM-dd';

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          const FileHeaderBar(
            itemCode: 'SITE-SETTINGS',
            title: '我的',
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
                            currentTheme == item.code
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: currentTheme == item.code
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
                  title: '体重单位',
                  englishTitle: 'Weight Unit',
                  child: Column(
                    children: [
                      for (final item in WeightUnitDict.items)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.label),
                          trailing: Icon(
                            weightUnit == item.code
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: weightUnit == item.code
                                ? colors.accentClass
                                : colors.textMuted,
                          ),
                          onTap: () {
                            ref.read(settingsRepositoryProvider).set(
                                  AppConstants.settingWeightUnit,
                                  item.code,
                                );
                          },
                        ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '日期格式',
                  englishTitle: 'Date Format',
                  child: Column(
                    children: [
                      for (final item in DateFormatDict.items)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.label),
                          trailing: Icon(
                            dateFormat == item.code
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: dateFormat == item.code
                                ? colors.accentClass
                                : colors.textMuted,
                          ),
                          onTap: () {
                            ref.read(settingsRepositoryProvider).set(
                                  AppConstants.settingDateFormat,
                                  item.code,
                                );
                          },
                        ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '字典管理',
                  englishTitle: 'Dictionaries',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('物种管理'),
                    subtitle: Text(
                      '物种与绑定的自定义事件类型',
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/species'),
                  ),
                ),
                SectionBlock(
                  title: '数据备份',
                  englishTitle: 'Backup',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _export(context, ref),
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const Text('导出 JSON'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _import(context, ref),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('导入 JSON'),
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '关于',
                  englishTitle: 'About',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '本地优先的宠物档案站点。为任意物种建立对象档案，'
                        '记录喂食、体重、护理、医疗与日程待办。'
                        '数据存于本机，可导出 JSON 备份。不登录，不上云。',
                        style: TextStyle(
                          color: colors.textMuted,
                          height: 1.55,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'VERSION ${AppConstants.appVersion}  ·  BUILD ${AppConstants.appBuild}',
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 11,
                          letterSpacing: 0.4,
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SITE-CB  ·  OFFLINE ARCHIVE',
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 10,
                          letterSpacing: 1,
                          color: colors.textMuted.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
