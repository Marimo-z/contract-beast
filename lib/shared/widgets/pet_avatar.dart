import 'dart:io';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../services/pet_avatar_storage.dart';

/// 档案头像：有本地文件则显示，否则用主题色爪印占位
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

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ColoredBox(
      color: colors.canvas,
      child: Center(
        child: Icon(
          Icons.pets,
          size: size * 0.48,
          color: colors.accentClass.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}
