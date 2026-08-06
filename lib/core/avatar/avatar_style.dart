import 'dart:typed_data';

import '../../data/db/app_database.dart';
import 'avatar_catalog.dart';

/// 头像展示所需的全部样式输入（宠物覆盖 + 物种默认）
class AvatarStyle {
  const AvatarStyle({
    this.photoPath,
    this.photoBytes,
    this.iconId,
    this.bgId,
    this.speciesCode,
    this.speciesPhotoPath,
    this.speciesIconId,
    this.speciesBgId,
  });

  /// 宠物相册图（相对路径）
  final String? photoPath;

  /// 未落盘的预览图（选图后）
  final Uint8List? photoBytes;

  /// 宠物层图标 / 底色覆盖
  final String? iconId;
  final String? bgId;

  final String? speciesCode;
  final String? speciesPhotoPath;
  final String? speciesIconId;
  final String? speciesBgId;

  bool get hasPetMark =>
      (iconId != null && iconId!.trim().isNotEmpty) ||
      (bgId != null && bgId!.trim().isNotEmpty);

  factory AvatarStyle.fromPet(Pet pet, SpeciesRow? species) {
    return AvatarStyle(
      photoPath: pet.avatarPath,
      iconId: pet.avatarIconId,
      bgId: pet.avatarBgId,
      speciesCode: pet.species.isEmpty ? null : pet.species,
      speciesPhotoPath: species?.defaultAvatarPath,
      speciesIconId: species?.avatarIconId,
      speciesBgId: species?.avatarBgId,
    );
  }

  factory AvatarStyle.fromSpecies(SpeciesRow species) {
    return AvatarStyle(
      speciesCode: species.code,
      speciesPhotoPath: species.defaultAvatarPath,
      speciesIconId: species.avatarIconId,
      speciesBgId: species.avatarBgId,
    );
  }

  AvatarStyle copyWith({
    String? photoPath,
    Uint8List? photoBytes,
    String? iconId,
    String? bgId,
    String? speciesCode,
    String? speciesPhotoPath,
    String? speciesIconId,
    String? speciesBgId,
    bool clearPhotoPath = false,
    bool clearPhotoBytes = false,
    bool clearIconId = false,
    bool clearBgId = false,
  }) {
    return AvatarStyle(
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      photoBytes: clearPhotoBytes ? null : (photoBytes ?? this.photoBytes),
      iconId: clearIconId ? null : (iconId ?? this.iconId),
      bgId: clearBgId ? null : (bgId ?? this.bgId),
      speciesCode: speciesCode ?? this.speciesCode,
      speciesPhotoPath: speciesPhotoPath ?? this.speciesPhotoPath,
      speciesIconId: speciesIconId ?? this.speciesIconId,
      speciesBgId: speciesBgId ?? this.speciesBgId,
    );
  }

  /// 解析最终矢量搭配（不含照片）
  ({String iconId, String bgId}) get resolvedMark => AvatarCatalog.resolveMark(
        petIconId: iconId,
        petBgId: bgId,
        speciesIconId: speciesIconId,
        speciesBgId: speciesBgId,
        speciesCode: speciesCode,
      );
}
