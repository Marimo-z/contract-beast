import 'dart:io';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_catalog.dart';
import '../../core/avatar/avatar_style.dart';
import '../../services/pet_avatar_storage.dart';
import 'avatar_mark.dart';

/// 档案头像：内存图 → 照片 → 宠物图标搭配 → 物种照片 → 物种图标搭配 → 警戒
class PetAvatar extends StatelessWidget {
  const PetAvatar({
    super.key,
    required this.style,
    this.size = 56,
    this.showFrame = true,
  });

  final AvatarStyle style;
  final double size;
  /// false 时仅绘制脸部（供详情页一体头像框外框使用）
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (!showFrame) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: ColoredBox(
            color: colors.canvas,
            child: _resolveFace(size),
          ),
        ),
      );
    }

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
    final bytes = style.photoBytes;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        width: faceSize,
        height: faceSize,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _afterPetPhoto(faceSize),
      );
    }

    final petPath = style.photoPath?.trim();
    if (petPath != null && petPath.isNotEmpty) {
      return _FileFace(
        relativePath: petPath,
        size: faceSize,
        fallback: _afterPetPhoto(faceSize),
      );
    }
    return _afterPetPhoto(faceSize);
  }

  Widget _afterPetPhoto(double faceSize) {
    if (style.hasPetMark) {
      return _markFace(
        faceSize,
        petIconId: style.iconId,
        petBgId: style.bgId,
      );
    }

    final speciesPath = style.speciesPhotoPath?.trim();
    if (speciesPath != null && speciesPath.isNotEmpty) {
      return _FileFace(
        relativePath: speciesPath,
        size: faceSize,
        fallback: _markFace(faceSize),
      );
    }
    return _markFace(faceSize);
  }

  Widget _markFace(
    double faceSize, {
    String? petIconId,
    String? petBgId,
  }) {
    final resolved = AvatarCatalog.resolveMark(
      petIconId: petIconId,
      petBgId: petBgId,
      speciesIconId: style.speciesIconId,
      speciesBgId: style.speciesBgId,
      speciesCode: style.speciesCode,
    );
    return AvatarMarkFace(
      iconId: resolved.iconId,
      bgId: resolved.bgId,
      size: faceSize,
    );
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
      future: PetAvatarStorage.resolveExisting(relativePath),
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
