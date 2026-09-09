import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_colors.dart';
import '../../core/changelog/app_changelog.dart';
import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../../core/dicts/timezone_options.dart';
import '../../data/repositories/providers.dart';
import '../../services/app_update_checker.dart';
import '../../services/pet_avatar_storage.dart';
import '../../services/reminder_notification_service.dart';
import '../../shared/widgets/app_feedback.dart';
import '../../shared/widgets/file_header_bar.dart';
import '../../shared/widgets/section_block.dart';
import 'theme_controller.dart';
import 'tip_support_card.dart';
import '../pets/pets_page.dart';

final weightUnitProvider = StreamProvider<String>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watch(AppConstants.settingWeightUnit, fallback: 'g');
});

final dateFormatProvider = StreamProvider<String>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watch(AppConstants.settingDateFormat, fallback: 'yyyy-MM-dd');
});

final timezoneProvider = StreamProvider<String>((ref) {
  return ref.watch(settingsRepositoryProvider).watch(
        AppConstants.settingTimezone,
        fallback: TimezoneOptions.defaultId,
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
      message: '将合并档案：宠物/事件按 id 覆盖；物种与事件类型按 code 合并。确定继续？',
      confirmLabel: '选择备份包',
    );
    if (!confirmed) return;

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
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
      PetAvatarStorage.invalidateCache();
      imageCache.clear();
      imageCache.clearLiveImages();
      if (context.mounted) {
        showAppSnack(
          context,
          '归档完成：宠物 ${summary.pets} · 事件 ${summary.events} · 待办 ${summary.reminders} · 账本 ${summary.expenses} · 相册 ${summary.albumPhotos}',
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
      message: '会清理临时文件、图片缓存，以及本机残留的备份 zip；不会动你的档案、事件和偏好设置。',
      confirmLabel: '清除',
    );
    if (!confirmed) return;

    try {
      imageCache.clear();
      imageCache.clearLiveImages();
      PetAvatarStorage.invalidateCache();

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

      // 文档目录里可能残留的备份 zip（不删 media/ 档案图）
      try {
        final docs = await getApplicationDocumentsDirectory();
        await for (final entity in docs.list(followLinks: false)) {
          if (entity is! File) continue;
          final name = p.basename(entity.path);
          if (name.startsWith('contract_beast_backup_') &&
              name.toLowerCase().endsWith('.zip')) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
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

  Future<void> _openUrl(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showAppSnack(context, '打不开链接，请稍后再试');
    }
  }

  Future<void> _openDeveloperGitHub(BuildContext context) async {
    await _openUrl(context, AppConstants.developerGitHubUrl);
  }

  Future<void> _checkUpdate(BuildContext context) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            SizedBox(width: 16),
            Expanded(child: Text('正在检查 GitHub 最新版本…')),
          ],
        ),
      ),
    );

    try {
      final remote = await AppUpdateChecker.fetchLatest();
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final current = AppConstants.appVersion;
      final hasUpdate =
          AppUpdateChecker.isRemoteNewer(current, remote.version);

      await showDialog<void>(
        context: context,
        builder: (ctx) {
          final colors = ctx.appColors;
          return AlertDialog(
            title: Text(hasUpdate ? '发现新版本' : '已经是最新版'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '当前：v$current',
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 12,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'GitHub：v${remote.version}',
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 12,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  hasUpdate
                      ? '有新安装包可用。下载后安装即可升级，你的本地档案不会被覆盖。'
                      : '你已经装的是最新正式版。',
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
                child: const Text('更新说明'),
              ),
              if (hasUpdate) ...[
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openUrl(context, remote.htmlUrl);
                  },
                  child: const Text('打开发布页'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openUrl(
                      context,
                      remote.apkDownloadUrl ?? AppConstants.releasesLatestUrl,
                    );
                  },
                  child: const Text('下载安装包'),
                ),
              ] else
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('好的'),
                ),
            ],
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = e is StateError ? e.message : '检查失败，请稍后再试';
      await showDialog<void>(
        context: context,
        builder: (ctx) {
          final colors = ctx.appColors;
          return AlertDialog(
            title: const Text('暂时查不到'),
            content: Text(
              '$message\n\n也可以打开官网或 GitHub 发布页手动查看。',
              style: TextStyle(
                color: colors.textPrimary,
                height: 1.45,
                fontSize: 14,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openUrl(context, AppConstants.siteUrl);
                },
                child: const Text('打开官网'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openUrl(context, AppConstants.releasesLatestUrl);
                },
                child: const Text('去 GitHub'),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final themeMode =
        ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;
    final currentTheme = themeMode == ThemeMode.dark
        ? ThemeModeDict.dark
        : ThemeModeDict.light;
    final weightUnit = ref.watch(weightUnitProvider).valueOrNull ?? 'g';
    final dateFormat =
        ref.watch(dateFormatProvider).valueOrNull ?? 'yyyy-MM-dd';
    final affinityOn =
        ref.watch(affinityEnabledProvider).valueOrNull ?? true;
    final timezoneId = TimezoneOptions.resolve(
      ref.watch(timezoneProvider).valueOrNull,
    );
    final timezoneOffset = TimezoneOptions.utcOffsetLabel(timezoneId);

    return Scaffold(
      body: Column(
        children: [
          const FileHeaderBar(
            itemCode: 'SITE-SETTINGS',
            title: '我的',
            subtitle: '偏好 · 备份 · 版本',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                SectionBlock(
                  title: '外观与格式',
                  englishTitle: 'Preferences',
                  trailing: _ThemeSegmentToggle(
                    isDark: currentTheme == ThemeModeDict.dark,
                    onSelectLight: () => ref
                        .read(themeControllerProvider)
                        .setMode(ThemeMode.light),
                    onSelectDark: () => ref
                        .read(themeControllerProvider)
                        .setMode(ThemeMode.dark),
                  ),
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
                                const _PrefLabel(text: '好感度'),
                                const SizedBox(height: 8),
                                _ChipRow(
                                  children: [
                                    _ChoiceChip(
                                      label: '开启',
                                      selected: affinityOn,
                                      onTap: () {
                                        ref
                                            .read(settingsRepositoryProvider)
                                            .set(
                                              AppConstants
                                                  .settingAffinityEnabled,
                                              '1',
                                            );
                                      },
                                    ),
                                    _ChoiceChip(
                                      label: '关闭',
                                      selected: !affinityOn,
                                      onTap: () {
                                        ref
                                            .read(settingsRepositoryProvider)
                                            .set(
                                              AppConstants
                                                  .settingAffinityEnabled,
                                              '0',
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
                                ref
                                    .read(settingsRepositoryProvider)
                                    .set(
                                      AppConstants.settingDateFormat,
                                      item.code,
                                    );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _PrefLabel(text: '时区 · $timezoneOffset'),
                      const SizedBox(height: 8),
                      InputDecorator(
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: colors.borderRule),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: colors.borderRule),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: TimezoneOptions.find(timezoneId) != null
                                ? timezoneId
                                : TimezoneOptions.defaultId,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(4),
                            items: [
                              for (final item in TimezoneOptions.items)
                                DropdownMenuItem(
                                  value: item.id,
                                  child: Text(
                                    '${item.label}  (${TimezoneOptions.utcOffsetLabel(item.id)})',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                            ],
                            onChanged: (value) async {
                              if (value == null || value == timezoneId) return;
                              try {
                                await ref
                                    .read(reminderNotificationServiceProvider)
                                    .setTimeZoneAndResync(value);
                                if (context.mounted) {
                                  showAppSnack(
                                    context,
                                    '时区已改为 ${TimezoneOptions.labelOf(value)}',
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  showAppSnack(context, '时区更新失败：$e');
                                }
                              }
                            },
                          ),
                        ),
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
                        icon: Icons.category_outlined,
                        title: '物种管理',
                        subtitle: '物种，以及绑定的自定义事件类型',
                        onTap: () => context.push('/settings/species'),
                      ),
                      _NavTile(
                        icon: Icons.upload_file_outlined,
                        title: '导出备份',
                        subtitle: '打包 zip（数据 + 头像 + 相册），一次带走',
                        onTap: () => _export(context, ref),
                      ),
                      _NavTile(
                        icon: Icons.download_outlined,
                        title: '导入备份',
                        subtitle: '选择 zip 备份包，合并进档案库',
                        onTap: () => _import(context, ref),
                      ),
                      _NavTile(
                        icon: Icons.cleaning_services_outlined,
                        title: '清除缓存',
                        subtitle: '临时文件、图片缓存与残留备份包',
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
                        subtitle: '从 GitHub 查询最新安装包',
                        onTap: () => _checkUpdate(context),
                      ),
                      _NavTile(
                        icon: Icons.campaign_outlined,
                        title: '更新说明',
                        subtitle: 'v${AppChangelog.latest.version} · ${AppChangelog.latest.title}',
                        onTap: () => context.push('/settings/changelog'),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
                SectionBlock(
                  title: '关于',
                  englishTitle: 'About',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SettingsPanel(
                        children: [
                          _NavTile(
                            icon: Icons.privacy_tip_outlined,
                            title: '隐私政策',
                            subtitle: '不收集用户数据 · 本地存档',
                            onTap: () => context.push('/settings/privacy'),
                            showDivider: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const TipSupportCard(),
                      const SizedBox(height: 10),
                      Container(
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
                              '本地宠物日常记录',
                              style: TextStyle(
                                color: colors.accentClass,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '帮你记下喂食、护理、体重和提醒等日常。\n'
                              '不用注册、不上云，数据只保存在你的手机里。\n'
                              '没有会员、没有广告，猫狗爬宠水族都能建档。',
                              style: TextStyle(
                                color: colors.textMuted,
                                height: 1.55,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Divider(height: 1, color: colors.borderRule),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '开发者：${AppConstants.developerName}',
                                    style: GoogleFonts.ibmPlexMono(
                                      fontSize: 12,
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _openDeveloperGitHub(context),
                                    borderRadius: BorderRadius.circular(4),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SvgPicture.asset(
                                            'assets/branding/github.svg',
                                            width: 18,
                                            height: 18,
                                            colorFilter: ColorFilter.mode(
                                              colors.textPrimary,
                                              BlendMode.srcIn,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'GitHub',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.accentClass,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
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

class _ThemeSegmentToggle extends StatelessWidget {
  const _ThemeSegmentToggle({
    required this.isDark,
    required this.onSelectLight,
    required this.onSelectDark,
  });

  final bool isDark;
  final VoidCallback onSelectLight;
  final VoidCallback onSelectDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: colors.borderRule),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeSegmentCell(
              label: '明亮',
              selected: !isDark,
              onTap: onSelectLight,
              left: true,
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: colors.borderRule,
            ),
            _ThemeSegmentCell(
              label: '暗色',
              selected: isDark,
              onTap: onSelectDark,
              left: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSegmentCell extends StatelessWidget {
  const _ThemeSegmentCell({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.left,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      child: ColoredBox(
        color: selected
            ? colors.accentClass.withValues(alpha: 0.14)
            : Colors.transparent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(left ? 12 : 10, 7, left ? 10 : 12, 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? colors.accentClass : colors.textMuted,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: children);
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
