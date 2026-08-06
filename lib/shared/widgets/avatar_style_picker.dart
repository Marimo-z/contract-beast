import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';
import 'avatar_mark.dart';
import 'pet_avatar.dart';

/// 图标 + 背景色搭配器：预览靠左、操作靠右；色板/图标同宽网格凑满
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
    this.previewSize = 96,
    this.previewOverride,
    this.actions,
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
  final bool asPetOverride;
  final bool showPreview;
  final double previewSize;
  /// 覆盖预览（如待保存的内存图）
  final Widget? previewOverride;
  /// 右侧竖排描边按钮，高度与头像对齐
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;
    const cols = AvatarCatalog.gridColumns;
    const gap = 8.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showPreview)
          SizedBox(
            height: previewSize,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                previewOverride ??
                    PetAvatar(
                      path: asPetOverride ? previewPath : speciesDefaultPath,
                      speciesCode: speciesCode,
                      speciesDefaultPath:
                          asPetOverride ? speciesDefaultPath : null,
                      iconId: asPetOverride ? iconId : null,
                      bgId: asPetOverride ? bgId : null,
                      speciesIconId: asPetOverride ? speciesIconId : iconId,
                      speciesBgId: asPetOverride ? speciesBgId : bgId,
                      size: previewSize,
                    ),
                const Spacer(),
                if (actions != null && actions!.isNotEmpty)
                  SizedBox(
                    width: 112,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < actions!.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Expanded(child: actions![i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (showPreview) const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cell = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Column(
              children: [
                _Grid(
                  columns: cols,
                  gap: gap,
                  itemCount: AvatarCatalog.backgrounds.length,
                  itemBuilder: (i) {
                    final bg = AvatarCatalog.backgrounds[i];
                    return _BgChip(
                      size: cell,
                      selected: bg.id == bgId,
                      color: bg.background(brightness),
                      border: colors.borderRule,
                      accent: colors.accentClass,
                      onTap: () => onBgChanged(bg.id),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _Grid(
                  columns: cols,
                  gap: gap,
                  itemCount: AvatarCatalog.icons.length,
                  itemBuilder: (i) {
                    final icon = AvatarCatalog.icons[i];
                    return _IconChip(
                      size: cell,
                      selected: icon.id == iconId,
                      iconId: icon.id,
                      bgId: bgId,
                      border: colors.borderRule,
                      accent: colors.accentClass,
                      onTap: () => onIconChanged(icon.id),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.columns,
    required this.gap,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int columns;
  final double gap;
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final rows = (itemCount / columns).ceil();
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Row(
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) SizedBox(width: gap),
                Expanded(
                  child: itemBuilder(r * columns + c),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _BgChip extends StatelessWidget {
  const _BgChip({
    required this.size,
    required this.selected,
    required this.color,
    required this.border,
    required this.accent,
    required this.onTap,
  });

  final double size;
  final bool selected;
  final Color color;
  final Color border;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: selected ? accent : border,
              width: selected ? 2 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({
    required this.size,
    required this.selected,
    required this.iconId,
    required this.bgId,
    required this.border,
    required this.accent,
    required this.onTap,
  });

  final double size;
  final bool selected;
  final String iconId;
  final String bgId;
  final Color border;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: selected ? accent : border,
              width: selected ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return AvatarMarkFace(
                  iconId: iconId,
                  bgId: bgId,
                  size: constraints.maxWidth,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

OutlinedButton avatarActionButton({
  required String label,
  required VoidCallback? onPressed,
}) {
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 0),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}
