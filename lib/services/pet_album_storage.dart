import 'dart:math';
import 'dart:typed_data';

import 'pet_avatar_storage.dart';

/// 宠物相册图片存储（复用头像压缩逻辑）
abstract final class PetAlbumStorage {
  static String relativePath({required int petId, required String fileId}) =>
      'media/pets/$petId/album/$fileId.jpg';

  static String _newId() {
    final ms = DateTime.now().millisecondsSinceEpoch;
    final r = Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '${ms}_$r';
  }

  static Future<String> saveCompressed({
    required int petId,
    required Uint8List sourceBytes,
  }) async {
    if (sourceBytes.lengthInBytes > PetAvatarStorage.maxSourceBytes) {
      throw StateError(
        '图片过大（>${PetAvatarStorage.maxSourceBytes ~/ (1024 * 1024)}MB），请换一张较小的图',
      );
    }
    final relative = relativePath(petId: petId, fileId: _newId());
    final compressed = PetAvatarStorage.compressBytes(sourceBytes);
    final file = await PetAvatarStorage.absoluteFile(relative);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(compressed, flush: true);
    PetAvatarStorage.invalidateCache(relative);
    return relative;
  }
}
