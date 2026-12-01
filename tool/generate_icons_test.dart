// Renders the FindBack logo (lib/widgets/app_logo.dart → LogoPainter) to all
// platform launcher-icon files, so the icon always matches the in-app logo.
//
// Run from the project root:   flutter test tool/generate_icons_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:findback/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _render(int px, LogoPainter painter) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, Size(px.toDouble(), px.toDouble()));
  final image = await recorder.endRecording().toImage(px, px);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<void> _write(String path, int px, LogoPainter painter) async {
  final f = File(path);
  f.parent.createSync(recursive: true);
  f.writeAsBytesSync(await _render(px, painter));
  // ignore: avoid_print
  print('  $path  (${px}px)');
}

/// ICO containing PNG-compressed entries (supported since Windows Vista).
Uint8List _ico(List<(int, Uint8List)> images) {
  final header = BytesBuilder()
    ..add(_u16(0))
    ..add(_u16(1))
    ..add(_u16(images.length));
  var offset = 6 + 16 * images.length;
  final dir = BytesBuilder();
  for (final (px, png) in images) {
    dir
      ..addByte(px >= 256 ? 0 : px)
      ..addByte(px >= 256 ? 0 : px)
      ..addByte(0)
      ..addByte(0)
      ..add(_u16(1))
      ..add(_u16(32))
      ..add(_u32(png.length))
      ..add(_u32(offset));
    offset += png.length;
  }
  final out = BytesBuilder()
    ..add(header.toBytes())
    ..add(dir.toBytes());
  for (final (_, png) in images) {
    out.add(png);
  }
  return out.toBytes();
}

List<int> _u16(int v) => [v & 0xff, (v >> 8) & 0xff];
List<int> _u32(int v) => [v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff];

void main() {
  testWidgets('generate launcher icons', (tester) async {
    await tester.runAsync(() async {
      const rounded = LogoPainter();
      const square = LogoPainter(squareTile: true);
      const maskable = LogoPainter(squareTile: true, glyphScale: 0.78);
      const fg = LogoPainter(background: false, glyphScale: 0.62);
      const bgOnly = _BackgroundOnly();

      // Brand master files
      await _write('assets/branding/logo_1024.png', 1024, rounded);
      await _write('assets/branding/logo_square_1024.png', 1024, square);

      // Android legacy + adaptive icons
      const android = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};
      const res = 'android/app/src/main/res';
      for (final e in android.entries) {
        await _write('$res/mipmap-${e.key}/ic_launcher.png', (48 * e.value).round(), rounded);
        await _write('$res/mipmap-${e.key}/ic_launcher_foreground.png',
            (108 * e.value).round(), fg);
        await _write('$res/mipmap-${e.key}/ic_launcher_background.png',
            (108 * e.value).round(), bgOnly);
      }
      Directory('$res/mipmap-anydpi-v26').createSync(recursive: true);
      File('$res/mipmap-anydpi-v26/ic_launcher.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''');
      // Native launch screen logo (shown before Flutter draws the splash)
      await _write('$res/drawable-nodpi/splash_logo.png', 288,
          const LogoPainter(inverted: true));

      // iOS (OS applies its own mask → full-bleed square)
      const iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents =
          jsonDecode(File('$iosDir/Contents.json').readAsStringSync()) as Map<String, dynamic>;
      for (final img in (contents['images'] as List).cast<Map<String, dynamic>>()) {
        final file = img['filename'] as String?;
        if (file == null) continue;
        final pt = double.parse((img['size'] as String).split('x').first);
        final scale = int.parse((img['scale'] as String).replaceAll('x', ''));
        await _write('$iosDir/$file', (pt * scale).round(), square);
      }

      // Web
      await _write('web/favicon.png', 64, rounded);
      await _write('web/icons/Icon-192.png', 192, rounded);
      await _write('web/icons/Icon-512.png', 512, rounded);
      await _write('web/icons/Icon-maskable-192.png', 192, maskable);
      await _write('web/icons/Icon-maskable-512.png', 512, maskable);

      // Windows
      final ico = <(int, Uint8List)>[];
      for (final px in [16, 24, 32, 48, 64, 128, 256]) {
        ico.add((px, await _render(px, rounded)));
      }
      File('windows/runner/resources/app_icon.ico').writeAsBytesSync(_ico(ico));
      // ignore: avoid_print
      print('  windows/runner/resources/app_icon.ico');
    });
  });
}

/// Just the gradient tile – background layer for Android adaptive icons.
class _BackgroundOnly extends LogoPainter {
  const _BackgroundOnly() : super(squareTile: true, glyphScale: 0);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5B4CF5), Color(0xFF9B4DFF), Color(0xFFE94BC8)],
        ).createShader(rect),
    );
  }
}
