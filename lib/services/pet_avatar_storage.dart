import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 本地头像读写与压缩（宠物 / 物种默认）
class PetAvatarStorage {
  PetAvatarStorage._();

  /// 选取原图上限（压缩前）
  static const maxSourceBytes = 8 * 1024 * 1024;

  /// 压缩后长边上限
  static const maxEdge = 800;

  /// JPEG 质量
  static const jpegQuality = 82;

  /// 相对应用文档目录的存储路径，写入 DB 的 avatarPath
  static String relativePathForPet(int petId) => 'media/pets/$petId.jpg';

  static String relativePathForSpecies(String speciesCode) =>
      'media/species/$speciesCode.jpg';

  static Future<Directory> _docs() => getApplicationDocumentsDirectory();

  /// 列表滚动复用：同一相对路径只解析一次是否存在
  static final Map<String, Future<File?>> _resolveCache = {};

  static Future<File> absoluteFile(String relativeOrAbsolute) async {
    if (p.isAbsolute(relativeOrAbsolute)) {
      return File(relativeOrAbsolute);
    }
    final root = await _docs();
    return File(p.join(root.path, relativeOrAbsolute));
  }

  /// 解析存在的本地文件；结果会缓存（写入/删除时请 [invalidateCache]）
  static Future<File?> resolveExisting(String relativeOrAbsolute) {
    final key = relativeOrAbsolute.trim();
    if (key.isEmpty) return Future.value(null);
    return _resolveCache.putIfAbsent(key, () async {
      final file = await absoluteFile(key);
      return await file.exists() ? file : null;
    });
  }

  static void invalidateCache([String? relativeOrAbsolute]) {
    if (relativeOrAbsolute == null || relativeOrAbsolute.trim().isEmpty) {
      _resolveCache.clear();
      return;
    }
    _resolveCache.remove(relativeOrAbsolute.trim());
  }

  /// 压缩并写入 `media/pets/{petId}.jpg`，返回相对路径
  static Future<String> saveCompressed({
    required int petId,
    required Uint8List sourceBytes,
  }) async {
    return _saveRelative(
      relative: relativePathForPet(petId),
      sourceBytes: sourceBytes,
    );
  }

  /// 压缩并写入物种默认头像
  static Future<String> saveSpeciesDefault({
    required String speciesCode,
    required Uint8List sourceBytes,
  }) async {
    return _saveRelative(
      relative: relativePathForSpecies(speciesCode),
      sourceBytes: sourceBytes,
    );
  }

  static Future<String> _saveRelative({
    required String relative,
    required Uint8List sourceBytes,
  }) async {
    if (sourceBytes.lengthInBytes > maxSourceBytes) {
      throw StateError(
        '图片过大（>${maxSourceBytes ~/ (1024 * 1024)}MB），请换一张较小的图',
      );
    }
    final compressed = compressBytes(sourceBytes);
    final file = await absoluteFile(relative);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(compressed, flush: true);
    invalidateCache(relative);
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
    final key = relativeOrAbsolute.trim();
    try {
      final file = await absoluteFile(key);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
    invalidateCache(key);
  }
}
