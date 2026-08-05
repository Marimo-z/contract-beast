import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 顶栏深色背景上的描边文字按钮
class HeaderOutlineButton extends StatelessWidget {
  const HeaderOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.textOnHeader,
        side: BorderSide(color: colors.textOnHeader.withValues(alpha: 0.75)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.textOnHeader,
          fontSize: 13,
        ),
      ),
    );
  }
}
