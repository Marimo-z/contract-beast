import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import '../../core/changelog/app_changelog.dart';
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
          text: '契约兽本地备份（含头像）',
        ),
      );
      if (context.mounted) {
        showAppSnack(context, '备份已打包出门，记得收好');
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
      message:
          '支持 .zip（含头像）或旧版 .json。会合并档案：宠物/事件按 id 覆盖；物种与事件类型按 code 合并。确定继续？',
      confirmLabel: '选择文件',
    );
    if (!confirmed) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['zip', 'json'],
    );
    if (file == null) return;
    final path = file.path;
    if (path == null) {
      if (context.mounted) {
        showAppSnack(context, '读不到这个文件路径');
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
          '归档完成：宠物 ${summary.pets} · 事件 ${summary.events} · 待办 ${summary.reminders} · 账本 ${summary.expenses}',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, '导入失败：$e');
      }
    }
  }

  Future<void> _clearCache(BuildContext context) async {
    final confirmed = await showAppConfirm(
      context,
      title: '清除缓存',
      message: '会清理临时文件与图片缓存，不会动你的档案、事件和备份偏好。',
      confirmLabel: '清除',
    );
    if (!confirmed) return;

    try {
      imageCache.clear();
      imageCache.clearLiveImages();

      Future<void> wipeDir(Directory dir) async {
        if (!await dir.exists()) return;
        await for (final entity in dir.list()) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }

      await wipeDir(await getTemporaryDirectory());
      try {
        await wipeDir(await getApplicationCacheDirectory());
      } catch (_) {}

      if (context.mounted) {
        showAppSnack(context, '缓存已清理');
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, '清理失败：$e');
      }
    }
  }

  Future<void> _checkUpdate(BuildContext context) async {
    final latest = AppChangelog.latest;
    final current = AppConstants.appVersion;
    final isLatest = current == latest.version;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final colors = ctx.appColors;
        return AlertDialog(
          title: Text(isLatest ? '已经是最新啦' : '发现新版本'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '当前：v$current（build ${AppConstants.appBuild}）',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 12,
                  color: colors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isLatest
                    ? '收容站今天没有新快递。公告里的最新也是 v${latest.version}，你已经到手了。'
                    : '公告里的最新是 v${latest.version}（${latest.title}）。\n'
                        '本包暂无在线升级通道，请向发放渠道索取新 APK 安装。',
                style: TextStyle(
                  color: colors.textPrimary,
                  height: 1.45,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push('/settings/changelog');
              },
              child: const Text('看公告'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('好的'),
            ),
          ],
        );
      },
    );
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
            subtitle: '偏好 · 备份 · 版本',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionBlock(
                  title: '外观与格式',
                  englishTitle: 'Preferences',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _PrefLabel(text: '主题'),
                                const SizedBox(height: 8),
                                _ChipRow(
                                  children: [
                                    for (final item in ThemeModeDict.items)
                                      _ChoiceChip(
                                        label: item.label,
                                        selected: currentTheme == item.code,
                                        onTap: () {
                                          ref
                                              .read(themeControllerProvider)
                                              .setMode(
                                                item.code == ThemeModeDict.dark
                                                    ? ThemeMode.dark
                                                    : ThemeMode.light,
                                              );
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _PrefLabel(text: '体重单位'),
                                const SizedBox(height: 8),
                                _ChipRow(
                                  children: [
                                    for (final item in WeightUnitDict.items)
                                      _ChoiceChip(
                                        label: item.shortLabel ?? item.label,
                                        selected: weightUnit == item.code,
                                        onTap: () {
                                          ref
                                              .read(settingsRepositoryProvider)
                                              .set(
                                                AppConstants.settingWeightUnit,
                                                item.code,
                                              );
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _PrefLabel(text: '日期格式'),
                      const SizedBox(height: 8),
                      _ChipRow(
                        children: [
                          for (final item in DateFormatDict.items)
                            _ChoiceChip(
                              label: item.label,
                              selected: dateFormat == item.code,
                              onTap: () {
                                ref.read(settingsRepositoryProvider).set(
                                      AppConstants.settingDateFormat,
                                      item.code,
                                    );
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '档案与备份',
                  englishTitle: 'Archive',
                  child: _SettingsPanel(
                    children: [
                      _NavTile(
                        icon: Icons.pets_outlined,
                        title: '物种管理',
                        subtitle: '物种，以及绑定的自定义事件类型',
                        onTap: () => context.push('/settings/species'),
                      ),
                      _NavTile(
                        icon: Icons.upload_file_outlined,
                        title: '导出备份',
                        subtitle: '打包 zip（数据 + 头像），一次带走',
                        onTap: () => _export(context, ref),
                      ),
                      _NavTile(
                        icon: Icons.download_outlined,
                        title: '导入备份',
                        subtitle: '支持 zip 或旧版 json，合并进档案库',
                        onTap: () => _import(context, ref),
                      ),
                      _NavTile(
                        icon: Icons.cleaning_services_outlined,
                        title: '清除缓存',
                        subtitle: '临时文件与图片缓存，不动档案数据',
                        onTap: () => _clearCache(context),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '版本',
                  englishTitle: 'Release',
                  child: _SettingsPanel(
                    children: [
                      _NavTile(
                        icon: Icons.system_update_alt_outlined,
                        title: '检查更新',
                        subtitle:
                            '当前 v${AppConstants.appVersion} · build ${AppConstants.appBuild}',
                        onTap: () => _checkUpdate(context),
                      ),
                      _NavTile(
                        icon: Icons.campaign_outlined,
                        title: '更新公告',
                        subtitle: AppChangelog.latest.title,
                        onTap: () => context.push('/settings/changelog'),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '关于',
                  englishTitle: 'About',
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: colors.borderRule),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: GoogleFonts.libreBaskerville(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '给毛孩子、鳞孩子、壳孩子准备的小本本',
                          style: TextStyle(
                            color: colors.accentClass,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '喂了啥、多重了、该消毒了……随手记一笔就行。\n'
                          '数据全在你手机里：不登录、不上云、不偷看。\n'
                          '没有会员，没有广告，只有一份会慢慢变厚的档案。\n'
                          '养啥都行——只要你愿意给它建档。',
                          style: TextStyle(
                            color: colors.textMuted,
                            height: 1.55,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: colors.borderRule),
                        const SizedBox(height: 10),
                        Text(
                          'v${AppConstants.appVersion}  ·  build ${AppConstants.appBuild}',
                          style: GoogleFonts.ibmPlexMono(
                            fontSize: 11,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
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

class _PrefLabel extends StatelessWidget {
  const _PrefLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: context.appColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected
          ? colors.accentClass.withValues(alpha: 0.12)
          : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(
          color: selected ? colors.accentClass : colors.borderRule,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? colors.accentClass : colors.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // 用 Material 铺底色，避免 ListTile 水波纹被中间不透明 Container 挡住
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: colors.borderRule),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: colors.accentClass),
          title: Text(
            title,
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          ),
          trailing: Icon(Icons.chevron_right, color: colors.textMuted),
          onTap: onTap,
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 56,
            color: colors.borderRule.withValues(alpha: 0.7),
          ),
      ],
    );
  }
}
