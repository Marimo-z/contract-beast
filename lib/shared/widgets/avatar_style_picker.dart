import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';
import '../../core/avatar/avatar_style.dart';
import 'avatar_mark.dart';
import 'pet_avatar.dart';

/// 图标 + 背景色搭配器：预览靠左、操作靠右；图标默认三行，可展开
class AvatarStylePicker extends StatefulWidget {
  const AvatarStylePicker({
    super.key,
    required this.preview,
    required this.selectedIconId,
    required this.selectedBgId,
    required this.onIconChanged,
    required this.onBgChanged,
    this.showPreview = true,
    this.previewSize = 96,
    this.actions,
  });

  /// 预览用完整样式（含待选照片字节）
  final AvatarStyle preview;
  final String selectedIconId;
  final String selectedBgId;
  final ValueChanged<String> onIconChanged;
  final ValueChanged<String> onBgChanged;
  final bool showPreview;
  final double previewSize;
  /// 右侧竖排描边按钮，高度与头像对齐
  final List<Widget>? actions;

  @override
  State<AvatarStylePicker> createState() => _AvatarStylePickerState();
}

class _AvatarStylePickerState extends State<AvatarStylePicker> {
  late bool _iconsExpanded;

  @override
  void initState() {
    super.initState();
    _iconsExpanded = _needsExpand(widget.selectedIconId);
  }

  @override
  void didUpdateWidget(covariant AvatarStylePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIconId != oldWidget.selectedIconId &&
        _needsExpand(widget.selectedIconId)) {
      _iconsExpanded = true;
    }
  }

  bool _needsExpand(String iconId) {
    final idx = AvatarCatalog.iconIndex(iconId);
    return idx >= AvatarCatalog.collapsedIconCount;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;
    const cols = AvatarCatalog.gridColumns;
    const gap = 8.0;
    final totalIcons = AvatarCatalog.icons.length;
    final visibleCount = _iconsExpanded
        ? totalIcons
        : AvatarCatalog.collapsedIconCount.clamp(0, totalIcons);
    final canToggle = totalIcons > AvatarCatalog.collapsedIconCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showPreview)
          SizedBox(
            height: widget.previewSize,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PetAvatar(
                  style: widget.preview,
                  size: widget.previewSize,
                ),
                const Spacer(),
                if (widget.actions != null && widget.actions!.isNotEmpty)
                  SizedBox(
                    width: 112,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.actions!.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          Expanded(child: widget.actions![i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (widget.showPreview) const SizedBox(height: 14),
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
                      selected: bg.id == widget.selectedBgId,
                      color: bg.background(brightness),
                      border: colors.borderRule,
                      accent: colors.accentClass,
                      onTap: () => widget.onBgChanged(bg.id),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _Grid(
                  columns: cols,
                  gap: gap,
                  itemCount: visibleCount,
                  itemBuilder: (i) {
                    final icon = AvatarCatalog.icons[i];
                    return _IconChip(
                      size: cell,
                      selected: icon.id == widget.selectedIconId,
                      iconId: icon.id,
                      bgId: widget.selectedBgId,
                      border: colors.borderRule,
                      accent: colors.accentClass,
                      onTap: () => widget.onIconChanged(icon.id),
                    );
                  },
                ),
                if (canToggle) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.center,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _iconsExpanded = !_iconsExpanded),
                      child: Text(_iconsExpanded ? '收起图标' : '更多图标'),
                    ),
                  ),
                ],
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
                  child: () {
                    final i = r * columns + c;
                    if (i >= itemCount) {
                      return const SizedBox.shrink();
                    }
                    return itemBuilder(i);
                  }(),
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
