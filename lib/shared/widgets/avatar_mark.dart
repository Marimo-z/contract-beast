import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';

/// 按 iconId + bgId 展示本地 SVG 图标（game-icons 统一风格）
class AvatarMarkFace extends StatelessWidget {
  const AvatarMarkFace({
    super.key,
    required this.iconId,
    required this.bgId,
    required this.size,
  });

  final String iconId;
  final String bgId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final brightness = Theme.of(context).brightness;
    final bg = AvatarCatalog.bgOf(bgId);
    final ink = bg.ink(brightness, colors);
    final id = AvatarCatalog.normalizeIconId(iconId) ??
        AvatarCatalog.warningIconId;
    final iconSize = size * 0.58;

    return ColoredBox(
      color: bg.background(brightness),
      child: Center(
        child: SvgPicture.asset(
          AvatarCatalog.assetPath(id),
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
