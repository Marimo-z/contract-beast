import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';
import 'avatar_mark.dart';
import 'pet_avatar.dart';

/// 图标 + 背景色搭配器（无说明文案）
class AvatarStylePicker extends StatelessWidget {
  const AvatarStylePicker({
    super.key,
    required this.iconId,
    required this.bgId,
    required this.onIconChanged,
    required this.onBgChanged,
    this.previewPath,
    this.speciesCode,
    this.speciesDefaultPath,
    this.speciesIconId,
    this.speciesBgId,
    this.asPetOverride = true,
    this.showPreview = true,
    this.previewSize = 72,
  });

  final String iconId;
  final String bgId;
  final ValueChanged<String> onIconChanged;
  final ValueChanged<String> onBgChanged;
  final String? previewPath;
  final String? speciesCode;
  final String? speciesDefaultPath;
  final String? speciesIconId;
  final String? speciesBgId;
  /// true：写入宠物覆盖层；false：预览为物种默认层（相册图仍优先）
  final bool asPetOverride;
  final bool showPreview;
  final double previewSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showPreview) ...[
          Center(
            child: PetAvatar(
              path: asPetOverride ? previewPath : speciesDefaultPath,
              speciesCode: speciesCode,
              speciesDefaultPath: asPetOverride ? speciesDefaultPath : null,
              iconId: asPetOverride ? iconId : null,
              bgId: asPetOverride ? bgId : null,
              speciesIconId: asPetOverride ? speciesIconId : iconId,
              speciesBgId: asPetOverride ? speciesBgId : bgId,
              size: previewSize,
            ),
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final bg in AvatarCatalog.backgrounds)
              _BgChip(
                selected: bg.id == bgId,
                color: bg.background(brightness),
                border: colors.borderRule,
                accent: colors.accentClass,
                onTap: () => onBgChanged(bg.id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final icon in AvatarCatalog.icons)
              _IconChip(
                selected: icon.id == iconId,
                iconId: icon.id,
                bgId: bgId,
                border: colors.borderRule,
                accent: colors.accentClass,
                onTap: () => onIconChanged(icon.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _BgChip extends StatelessWidget {
  const _BgChip({
    required this.selected,
    required this.color,
    required this.border,
    required this.accent,
    required this.onTap,
  });

  final bool selected;
  final Color color;
  final Color border;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? accent : border,
            width: selected ? 2 : 1,
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({
    required this.selected,
    required this.iconId,
    required this.bgId,
    required this.border,
    required this.accent,
    required this.onTap,
  });

  final bool selected;
  final String iconId;
  final String bgId;
  final Color border;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? accent : border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: AvatarMarkFace(iconId: iconId, bgId: bgId, size: 44),
      ),
    );
  }
}
