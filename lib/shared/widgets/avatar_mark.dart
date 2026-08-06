import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';

/// 按 iconId + bgId 绘制本地矢量头像（零图片资产）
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
    final accent = bg.accent(brightness, colors);
    return ColoredBox(
      color: bg.background(brightness),
      child: CustomPaint(
        size: Size.square(size),
        painter: AvatarMarkPainter(
          iconId: iconId,
          ink: ink,
          seal: accent,
          muted: colors.textMuted.withValues(alpha: 0.28),
        ),
      ),
    );
  }
}

class AvatarMarkPainter extends CustomPainter {
  AvatarMarkPainter({
    required this.iconId,
    required this.ink,
    required this.seal,
    required this.muted,
  });

  final String iconId;
  final Color ink;
  final Color seal;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final fill = Paint()..color = ink;
    final accent = Paint()..color = seal;

    final frame = Paint()
      ..color = muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, s * 0.016);
    canvas.drawRect(
      Rect.fromLTWH(s * 0.1, s * 0.1, s * 0.8, s * 0.8),
      frame,
    );

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s / 100);

    switch (iconId) {
      case 'cat':
        _cat(canvas, fill);
      case 'dog':
        _dog(canvas, fill);
      case 'rabbit':
        _rabbit(canvas, fill);
      case 'hamster':
        _hamster(canvas, fill);
      case 'guinea_pig':
        _guinea(canvas, fill);
      case 'hedgehog':
        _hedgehog(canvas, fill, accent);
      case 'bird':
        _bird(canvas, fill);
      case 'fish':
        _fish(canvas, fill);
      case 'turtle':
        _turtle(canvas, fill, accent);
      case 'axolotl':
        _axolotl(canvas, fill, accent);
      case 'frog':
        _frog(canvas, fill);
      case 'snake':
        _snake(canvas, fill);
      case 'gecko':
        _gecko(canvas, fill);
      case 'lizard':
        _lizard(canvas, fill);
      case 'spider':
        _spider(canvas, fill);
      case 'hermit_crab':
        _crab(canvas, fill, accent);
      case 'warning':
        _warning(canvas, fill, accent, muted);
      default:
        _warning(canvas, fill, accent, muted);
    }
    canvas.restore();
  }

  void _warning(Canvas c, Paint ink, Paint seal, Color muted) {
    // 坐标系已是中心缩放；画警戒三角
    final path = Path()
      ..moveTo(0, -28)
      ..lineTo(28, 22)
      ..lineTo(-28, 22)
      ..close();
    c.drawPath(
      path,
      Paint()
        ..color = seal.color.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    c.drawPath(
      path,
      Paint()
        ..color = seal.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.miter,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-2.5, -12, 5, 18),
        const Radius.circular(0.5),
      ),
      Paint()..color = seal.color,
    );
    c.drawCircle(const Offset(0, 14), 3.2, Paint()..color = seal.color);
  }

  void _cat(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-22, -10, 44, 36), p);
    c.drawPath(
      Path()
        ..moveTo(-18, -6)
        ..lineTo(-12, -28)
        ..lineTo(-2, -8)
        ..close(),
      p,
    );
    c.drawPath(
      Path()
        ..moveTo(18, -6)
        ..lineTo(12, -28)
        ..lineTo(2, -8)
        ..close(),
      p,
    );
  }

  void _dog(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-20, -8, 40, 34), p);
    c.drawOval(const Rect.fromLTWH(-28, -2, 14, 20), p);
    c.drawOval(const Rect.fromLTWH(14, -2, 14, 20), p);
    c.drawOval(const Rect.fromLTWH(-8, 18, 16, 12), p);
  }

  void _rabbit(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-18, 0, 36, 30), p);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-16, -34, 10, 36),
        const Radius.circular(5),
      ),
      p,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, -34, 10, 36),
        const Radius.circular(5),
      ),
      p,
    );
  }

  void _hamster(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-24, -14, 48, 38), p);
    c.drawCircle(const Offset(-18, 2), 10, p);
    c.drawCircle(const Offset(18, 2), 10, p);
  }

  void _guinea(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-28, -12, 56, 32), p);
    c.drawOval(const Rect.fromLTWH(-12, -22, 24, 18), p);
  }

  void _hedgehog(Canvas c, Paint body, Paint spike) {
    c.drawOval(const Rect.fromLTWH(-24, -8, 48, 30), body);
    for (var i = -3; i <= 3; i++) {
      final x = i * 7.0;
      c.drawPath(
        Path()
          ..moveTo(x - 3, -6)
          ..lineTo(x, -28 + (i.abs() * 1.5))
          ..lineTo(x + 3, -6)
          ..close(),
        spike,
      );
    }
  }

  void _bird(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-16, -10, 32, 28), p);
    c.drawPath(
      Path()
        ..moveTo(12, -2)
        ..lineTo(28, 2)
        ..lineTo(12, 8)
        ..close(),
      p,
    );
    c.drawPath(
      Path()
        ..moveTo(-8, 0)
        ..quadraticBezierTo(-28, -18, -6, -16)
        ..close(),
      p,
    );
  }

  void _fish(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-22, -12, 40, 24), p);
    c.drawPath(
      Path()
        ..moveTo(16, 0)
        ..lineTo(32, -12)
        ..lineTo(32, 12)
        ..close(),
      p,
    );
  }

  void _turtle(Canvas c, Paint shell, Paint limb) {
    c.drawOval(const Rect.fromLTWH(-26, -14, 52, 36), shell);
    c.drawOval(const Rect.fromLTWH(-10, -26, 20, 16), limb);
    c.drawOval(const Rect.fromLTWH(-30, 4, 12, 10), limb);
    c.drawOval(const Rect.fromLTWH(18, 4, 12, 10), limb);
  }

  void _axolotl(Canvas c, Paint body, Paint gill) {
    c.drawOval(const Rect.fromLTWH(-20, -8, 40, 24), body);
    c.drawOval(const Rect.fromLTWH(-8, -20, 16, 16), body);
    for (final side in [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(side * 10, -14)
          ..quadraticBezierTo(side * 28, -28, side * 8, -22)
          ..quadraticBezierTo(side * 26, -10, side * 10, -10)
          ..close(),
        gill,
      );
    }
  }

  void _frog(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-22, -6, 44, 28), p);
    c.drawCircle(const Offset(-12, -14), 9, p);
    c.drawCircle(const Offset(12, -14), 9, p);
  }

  void _snake(Canvas c, Paint p) {
    final path = Path()
      ..moveTo(-28, 8)
      ..quadraticBezierTo(-10, -24, 0, 0)
      ..quadraticBezierTo(10, 24, 28, -6);
    c.drawPath(
      path,
      Paint()
        ..color = p.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    c.drawCircle(const Offset(28, -6), 7, p);
  }

  void _gecko(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-18, -10, 36, 22), p);
    c.drawOval(const Rect.fromLTWH(-8, -22, 16, 14), p);
    c.drawPath(
      Path()
        ..moveTo(14, 0)
        ..quadraticBezierTo(30, 8, 26, 20)
        ..quadraticBezierTo(18, 10, 10, 6)
        ..close(),
      p,
    );
  }

  void _lizard(Canvas c, Paint p) {
    c.drawOval(const Rect.fromLTWH(-22, -8, 44, 18), p);
    c.drawOval(const Rect.fromLTWH(-10, -20, 18, 14), p);
    c.drawPath(
      Path()
        ..moveTo(18, 0)
        ..lineTo(34, 10)
        ..lineTo(16, 8)
        ..close(),
      p,
    );
  }

  void _spider(Canvas c, Paint p) {
    c.drawCircle(Offset.zero, 12, p);
    c.drawCircle(const Offset(0, -14), 8, p);
    final leg = Paint()
      ..color = p.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = -10.0 + i * 7;
      c.drawLine(Offset(-10, y), Offset(-30, y - 8 + i), leg);
      c.drawLine(Offset(10, y), Offset(30, y - 8 + i), leg);
    }
  }

  void _crab(Canvas c, Paint body, Paint claw) {
    c.drawOval(const Rect.fromLTWH(-18, -8, 36, 24), body);
    c.drawPath(
      Path()
        ..moveTo(-18, -2)
        ..lineTo(-32, -14)
        ..lineTo(-28, 2)
        ..close(),
      claw,
    );
    c.drawPath(
      Path()
        ..moveTo(18, -2)
        ..lineTo(32, -14)
        ..lineTo(28, 2)
        ..close(),
      claw,
    );
  }

  @override
  bool shouldRepaint(covariant AvatarMarkPainter oldDelegate) =>
      oldDelegate.iconId != iconId ||
      oldDelegate.ink != ink ||
      oldDelegate.seal != seal ||
      oldDelegate.muted != muted;
}
