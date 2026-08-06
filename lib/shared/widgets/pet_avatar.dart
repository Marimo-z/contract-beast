import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../services/pet_avatar_storage.dart';

/// 档案头像：有本地文件则显示，否则用 SCP 风警戒占位
class PetAvatar extends StatelessWidget {
  const PetAvatar({
    super.key,
    this.path,
    this.size = 56,
    this.borderRadius = 4,
  });

  final String? path;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.canvas,
            border: Border.all(color: colors.borderRule),
          ),
          child: path == null || path!.trim().isEmpty
              ? _DefaultAvatar(size: size)
              : FutureBuilder<File>(
                  future: PetAvatarStorage.absoluteFile(path!.trim()),
                  builder: (context, snap) {
                    final file = snap.data;
                    if (file == null) {
                      return _DefaultAvatar(size: size);
                    }
                    return Image.file(
                      file,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _DefaultAvatar(size: size),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// 复古警戒三角：羊皮纸底 + 封印红描边，偏 SCP 收容风格
class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ColoredBox(
      color: colors.canvas,
      child: CustomPaint(
        size: Size.square(size),
        painter: _ScpWarningPainter(
          ink: colors.accentSeal.withValues(alpha: 0.88),
          muted: colors.textMuted.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _ScpWarningPainter extends CustomPainter {
  _ScpWarningPainter({required this.ink, required this.muted});

  final Color ink;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;
    final cy = size.height / 2 + s * 0.02;
    final side = s * 0.62;
    final h = side * math.sqrt(3) / 2;

    Offset tip(double dx, double dy) => Offset(cx + dx, cy + dy);

    final path = Path()
      ..moveTo(tip(0, -h * 0.62).dx, tip(0, -h * 0.62).dy)
      ..lineTo(tip(side / 2, h * 0.38).dx, tip(side / 2, h * 0.38).dy)
      ..lineTo(tip(-side / 2, h * 0.38).dx, tip(-side / 2, h * 0.38).dy)
      ..close();

    // 外层细框（档案感）
    final outer = Paint()
      ..color = muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, s * 0.018);
    canvas.drawRect(
      Rect.fromLTWH(s * 0.08, s * 0.08, s * 0.84, s * 0.84),
      outer,
    );

    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, s * 0.045)
      ..strokeJoin = StrokeJoin.miter;

    final fill = Paint()
      ..color = ink.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);

    // 感叹号
    final bar = Paint()
      ..color = ink
      ..style = PaintingStyle.fill;
    final barW = math.max(1.8, s * 0.055);
    final barTop = cy - h * 0.28;
    final barBot = cy + h * 0.08;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - barW / 2, barTop, cx + barW / 2, barBot),
        const Radius.circular(0.5),
      ),
      bar,
    );
    canvas.drawCircle(Offset(cx, cy + h * 0.2), barW * 0.72, bar);
  }

  @override
  bool shouldRepaint(covariant _ScpWarningPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.muted != muted;
}
