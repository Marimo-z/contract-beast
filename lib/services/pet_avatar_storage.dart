import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 本地宠物头像读写与压缩
class PetAvatarStorage {
  PetAvatarStorage._();

  /// 选取原图上限（压缩前）
  static const maxSourceBytes = 8 * 1024 * 1024;

  /// 压缩后长边上限
  static const maxEdge = 800;

  /// JPEG 质量
  static const jpegQuality = 82;

  static const defaultAsset = 'assets/branding/pet_avatar_default.jpg';

  /// 相对应用文档目录的存储路径，写入 DB 的 avatarPath
  static String relativePathForPet(int petId) => 'media/pets/$petId.jpg';

  static Future<Directory> _docs() => getApplicationDocumentsDirectory();

  static Future<File> absoluteFile(String relativeOrAbsolute) async {
    if (p.isAbsolute(relativeOrAbsolute)) {
      return File(relativeOrAbsolute);
    }
    final root = await _docs();
    return File(p.join(root.path, relativeOrAbsolute));
  }

  /// 压缩并写入 `media/pets/{petId}.jpg`，返回相对路径
  static Future<String> saveCompressed({
    required int petId,
    required Uint8List sourceBytes,
  }) async {
    if (sourceBytes.lengthInBytes > maxSourceBytes) {
      throw StateError(
        '图片过大（>${maxSourceBytes ~/ (1024 * 1024)}MB），请换一张较小的图',
      );
    }
    final compressed = compressBytes(sourceBytes);
    final relative = relativePathForPet(petId);
    final file = await absoluteFile(relative);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(compressed, flush: true);
    return relative;
  }

  static Uint8List compressBytes(Uint8List sourceBytes) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw StateError('无法识别的图片格式');
    }
    img.Image oriented = img.bakeOrientation(decoded);
    final w = oriented.width;
    final h = oriented.height;
    final longEdge = w > h ? w : h;
    if (longEdge > maxEdge) {
      oriented = img.copyResize(
        oriented,
        width: w >= h ? maxEdge : null,
        height: h > w ? maxEdge : null,
        interpolation: img.Interpolation.average,
      );
    }
    return Uint8List.fromList(img.encodeJpg(oriented, quality: jpegQuality));
  }

  static Future<void> deleteIfExists(String? relativeOrAbsolute) async {
    if (relativeOrAbsolute == null || relativeOrAbsolute.trim().isEmpty) {
      return;
    }
    try {
      final file = await absoluteFile(relativeOrAbsolute.trim());
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
