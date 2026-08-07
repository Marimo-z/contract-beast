import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';

/// 性格线框镂空图标（Lucide stroke，随主题着色）
class PersonalityIcon extends StatelessWidget {
  const PersonalityIcon({
    super.key,
    required this.code,
    this.size = 16,
    this.color,
  });

  final String code;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final asset = PersonalityDict.assetOf(code);
    if (asset == null) return SizedBox(width: size, height: size);

    final ink = color ?? context.appColors.textMuted;
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
      fit: BoxFit.contain,
    );
  }
}

/// 下拉/详情用：图标 + 文案
class PersonalityLabel extends StatelessWidget {
  const PersonalityLabel({
    super.key,
    required this.item,
    this.iconSize = 16,
  });

  final DictItem item;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.icon != null) ...[
          PersonalityIcon(code: item.code, size: iconSize),
          const SizedBox(width: 8),
        ],
        Text(item.label),
      ],
    );
  }
}
