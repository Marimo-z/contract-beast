import 'dart:io';

import 'package:image/image.dart' as img;

void main() {
  final src = File('assets/branding/pet_avatar_default.png');
  final bytes = src.readAsBytesSync();
  final decoded = img.decodeImage(bytes)!;
  final resized = img.copyResize(
    decoded,
    width: 512,
    height: 512,
    interpolation: img.Interpolation.average,
  );
  final out = img.encodeJpg(resized, quality: 82);
  File('assets/branding/pet_avatar_default.jpg').writeAsBytesSync(out);
  src.deleteSync();
  stdout.writeln('jpg bytes: ${out.length}');
}
