import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../core/event_icons/event_icon_catalog.dart';

/// 事件类型图标（本地 Lucide SVG，随主题着色）
class EventTypeIcon extends StatelessWidget {
  const EventTypeIcon({
    super.key,
    this.icon,
    this.code,
    this.size = 20,
    this.color,
  });

  final String? icon;
  final String? code;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final id = EventIconCatalog.resolve(icon: icon, code: code);
    final ink = color ?? context.appColors.accentClass;
    return SvgPicture.asset(
      EventIconCatalog.assetPath(id),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
      fit: BoxFit.contain,
    );
  }
}
