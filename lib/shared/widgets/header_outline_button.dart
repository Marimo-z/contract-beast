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
        side: BorderSide(
          color: colors.textOnHeader.withValues(alpha: 0.85),
          width: 1.4,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        minimumSize: const Size(0, 40),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.textOnHeader,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
    );
  }
}
