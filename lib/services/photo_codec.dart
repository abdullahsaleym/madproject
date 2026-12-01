import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// A photo ready to store in Firestore: a full-size JPEG (≤ ~150 KB) and a
/// small thumbnail (~10 KB) for lists.
class EncodedPhoto {
  final Uint8List full;
  final Uint8List thumb;
  const EncodedPhoto(this.full, this.thumb);
}

/// Firestore documents are limited to 1 MB, so photos are shrunk before saving.
class PhotoCodec {
  const PhotoCodec._();

  static const fullSize = 900;
  static const thumbSize = 220;

  /// Resizes and re-encodes [bytes] off the UI thread (where supported).
  static Future<EncodedPhoto> encode(Uint8List bytes) => compute(_encode, bytes);

  static EncodedPhoto _encode(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Unsupported image format');
    final upright = img.bakeOrientation(decoded);
    return EncodedPhoto(
      _jpeg(upright, fullSize, quality: 72, maxBytes: 300 * 1024),
      _jpeg(upright, thumbSize, quality: 65, maxBytes: 40 * 1024),
    );
  }

  static Uint8List _jpeg(img.Image src, int maxSide,
      {required int quality, required int maxBytes}) {
    var side = maxSide;
    var q = quality;
    while (true) {
      final resized = src.width >= src.height
          ? (src.width > side ? img.copyResize(src, width: side) : src)
          : (src.height > side ? img.copyResize(src, height: side) : src);
      final out = img.encodeJpg(resized, quality: q);
      if (out.length <= maxBytes || side < 200) return out;
      // Still too big: shrink further and lower quality a little.
      side = (side * 0.8).round();
      q = (q - 8).clamp(40, 95);
    }
  }
}
