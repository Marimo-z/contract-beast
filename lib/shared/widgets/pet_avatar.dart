import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../services/pet_avatar_storage.dart';
import 'species_mark.dart';

/// 档案头像回退：宠物图 → 物种自定义默认图 → 预置剪影 → 全站警戒占位
class PetAvatar extends StatelessWidget {
  const PetAvatar({
    super.key,
    this.path,
    this.speciesCode,
    this.speciesDefaultPath,
    this.size = 56,
  });

  final String? path;
  final String? speciesCode;
  final String? speciesDefaultPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final inner = size - 8;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArchiveFramePainter(
          outer: colors.borderRule,
          inner: colors.accentClass.withValues(alpha: 0.55),
          corner: colors.accentSeal.withValues(alpha: 0.7),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              width: inner,
              height: inner,
              child: ColoredBox(
                color: colors.canvas,
                child: _resolveFace(inner),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _resolveFace(double faceSize) {
    final petPath = path?.trim();
    if (petPath != null && petPath.isNotEmpty) {
      return _FileFace(
        relativePath: petPath,
        size: faceSize,
        fallback: _speciesOrGlobal(faceSize),
      );
    }
    return _speciesOrGlobal(faceSize);
  }

  Widget _speciesOrGlobal(double faceSize) {
    final speciesPath = speciesDefaultPath?.trim();
    if (speciesPath != null && speciesPath.isNotEmpty) {
      return _FileFace(
        relativePath: speciesPath,
        size: faceSize,
        fallback: _builtinOrWarning(faceSize),
      );
    }
    return _builtinOrWarning(faceSize);
  }

  Widget _builtinOrWarning(double faceSize) {
    if (hasBuiltinSpeciesMark(speciesCode)) {
      return SpeciesMarkAvatar(speciesCode: speciesCode!, size: faceSize);
    }
    return _WarningAvatar(size: faceSize);
  }
}

class _FileFace extends StatelessWidget {
  const _FileFace({
    required this.relativePath,
    required this.size,
    required this.fallback,
  });

  final String relativePath;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File?>(
      future: () async {
        final file = await PetAvatarStorage.absoluteFile(relativePath);
        return await file.exists() ? file : null;
      }(),
      builder: (context, snap) {
        final file = snap.data;
        if (file == null) return fallback;
        return Image.file(
          file,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      },
    );
  }
}

/// 复古警戒三角：自定义物种无默认图时使用
class _WarningAvatar extends StatelessWidget {
  const _WarningAvatar({required this.size});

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

/// 档案框：双边线 + 封印色角标
class _ArchiveFramePainter extends CustomPainter {
  _ArchiveFramePainter({
    required this.outer,
    required this.inner,
    required this.corner,
  });

  final Color outer;
  final Color inner;
  final Color corner;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = rect.deflate(1.2);
    final outerPaint = Paint()
      ..color = outer
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final innerPaint = Paint()
      ..color = inner
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.6), const Radius.circular(3)),
      outerPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(inset.deflate(2.2), const Radius.circular(2)),
      innerPaint,
    );

    final mark = size.shortestSide * 0.14;
    final cornerPaint = Paint()..color = corner;
    final path = Path()
      ..moveTo(size.width - mark - 2, 2)
      ..lineTo(size.width - 2, 2)
      ..lineTo(size.width - 2, mark + 2)
      ..close();
    canvas.drawPath(path, cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _ArchiveFramePainter oldDelegate) =>
      oldDelegate.outer != outer ||
      oldDelegate.inner != inner ||
      oldDelegate.corner != corner;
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
