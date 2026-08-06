import 'package:flutter/material.dart';

import '../../core/avatar/avatar_catalog.dart';
import 'avatar_mark.dart';

/// 兼容旧调用：按物种 code 画内置剪影
bool hasBuiltinSpeciesMark(String? code) => AvatarCatalog.hasIcon(code);

class SpeciesMarkAvatar extends StatelessWidget {
  const SpeciesMarkAvatar({
    super.key,
    required this.speciesCode,
    required this.size,
    this.bgId = AvatarCatalog.defaultBgId,
  });

  final String speciesCode;
  final double size;
  final String bgId;

  @override
  Widget build(BuildContext context) {
    final icon = AvatarCatalog.hasIcon(speciesCode)
        ? speciesCode
        : AvatarCatalog.warningIconId;
    return AvatarMarkFace(iconId: icon, bgId: bgId, size: size);
  }
}
