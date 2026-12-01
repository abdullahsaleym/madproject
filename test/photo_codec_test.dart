import 'package:findback/services/photo_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('large photos are shrunk to fit in Firestore', () async {
    // A noisy 3000×2000 image compresses badly, like a real camera photo.
    final src = img.Image(width: 3000, height: 2000);
    for (final p in src) {
      p.setRgb((p.x * 7 + p.y * 13) % 256, (p.x * p.y) % 256, (p.x ^ p.y) % 256);
    }
    final encoded = await PhotoCodec.encode(img.encodeJpg(src, quality: 95));

    final full = img.decodeJpg(encoded.full)!;
    expect(full.width, lessThanOrEqualTo(PhotoCodec.fullSize));
    expect(full.width / full.height, closeTo(1.5, 0.01)); // aspect ratio kept
    expect(encoded.full.length, lessThan(300 * 1024));
    expect(encoded.thumb.length, lessThan(40 * 1024));
    expect(img.decodeJpg(encoded.thumb)!.width, lessThanOrEqualTo(PhotoCodec.thumbSize));
  });
}
