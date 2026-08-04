import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../data/repositories/providers.dart';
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导出：${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导入备份'),
        content: const Text(
          '将按 id 合并（upsert）宠物、事件类型、事件与设置。不会清空现有未冲突数据。确认继续？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('选择文件'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: false,
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('无法读取所选文件路径')),
        );
      }
      return;
    }

    try {
      final summary = await ref
          .read(backupRepositoryProvider)
          .importFromFile(File(path));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '导入完成：宠物 ${summary.pets} / 类型 ${summary.eventTypes} / 事件 ${summary.events} / 设置 ${summary.settings}',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败：$e')),
        );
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
            subtitle: '主题 · 单位 · 备份 · 自定义类型',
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
                      const SizedBox(height: 8),
                      Text(
                        '首版备份含宠物、事件类型、事件与设置；图片文件不打包。',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '事件类型',
                  englishTitle: 'Event Types',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('管理自定义事件类型'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/settings/event-types'),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
