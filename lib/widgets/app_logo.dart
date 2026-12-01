import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// FindBack logo: a location pin (where it was lost / found) whose lens holds
/// a "return" arrow (getting it back), with an AI sparkle on top.
///
/// The same painter is used for the in-app logo and to render the launcher
/// icons (see tool/generate_icons_test.dart), so they always stay in sync.
class AppLogo extends StatelessWidget {
  final double size;

  /// White tile with gradient glyph (for gradient backgrounds) instead of
  /// gradient tile with white glyph.
  final bool inverted;
  final bool shadow;

  const AppLogo({super.key, this.size = 64, this.inverted = false, this.shadow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: shadow
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.26),
              boxShadow: [
                BoxShadow(
                  color: (inverted ? Colors.black : AppColors.primary)
                      .withValues(alpha: 0.28),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.12),
                ),
              ],
            )
          : null,
      child: CustomPaint(painter: LogoPainter(inverted: inverted)),
    );
  }
}

/// Wordmark: logo + "FindBack" with the "Back" half in gradient.
class AppWordmark extends StatelessWidget {
  final double size;
  final bool light;
  const AppWordmark({super.key, this.size = 28, this.light = false});

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      letterSpacing: -size * 0.03,
      color: light ? Colors.white : AppColors.textPrimary,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogo(size: size * 1.3, inverted: light, shadow: false),
        SizedBox(width: size * 0.35),
        Text('Find', style: base),
        light
            ? Text('Back', style: base.copyWith(color: const Color(0xFFFFE27A)))
            : ShaderMask(
                shaderCallback: (r) => AppGradients.ai.createShader(r),
                child: Text('Back', style: base.copyWith(color: Colors.white)),
              ),
      ],
    );
  }
}

class LogoPainter extends CustomPainter {
  final bool inverted;

  /// Draw the rounded gradient tile behind the glyph.
  final bool background;

  /// Square (unrounded) tile – for iOS / store icons that are masked by the OS.
  final bool squareTile;

  /// Glyph scale relative to the canvas (smaller for adaptive-icon safe zone).
  final double glyphScale;

  const LogoPainter({
    this.inverted = false,
    this.background = true,
    this.squareTile = false,
    this.glyphScale = 1,
  });

  static const _sparkle = Color(0xFFFFE27A);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & Size(s, s);
    final gradient = AppGradients.brand.createShader(rect);

    final tileColor = Paint()..shader = inverted ? null : gradient;
    if (inverted) tileColor.color = Colors.white;
    final glyphPaint = Paint()..isAntiAlias = true;
    if (inverted) {
      glyphPaint.shader = gradient;
    } else {
      glyphPaint.color = Colors.white;
    }
    final holePaint = Paint();
    if (inverted) {
      holePaint.color = Colors.white;
    } else {
      holePaint.shader = gradient;
    }

    if (background) {
      if (squareTile) {
        canvas.drawRect(rect, tileColor);
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(s * 0.26)), tileColor);
      }
      // soft highlight blobs for depth, clipped to the tile shape
      if (!inverted) {
        canvas.save();
        if (squareTile) {
          canvas.clipRect(rect);
        } else {
          canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.26)));
        }
        canvas.drawCircle(Offset(s * 0.12, s * 0.1), s * 0.38,
            Paint()..color = Colors.white.withValues(alpha: 0.10));
        canvas.drawCircle(Offset(s * 0.98, s * 1.02), s * 0.36,
            Paint()..color = Colors.white.withValues(alpha: 0.07));
        canvas.restore();
      }
    }

    canvas.save();
    canvas.translate(s / 2, s / 2);
    canvas.scale(glyphScale);
    canvas.translate(-s / 2, -s / 2);

    // ── Shadow under the pin
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.835), width: s * 0.30, height: s * 0.07),
      Paint()
        ..color = (inverted ? AppColors.primary : Colors.black).withValues(alpha: 0.16),
    );

    // ── Pin body
    final c = Offset(s * 0.5, s * 0.42);
    final r = s * 0.25;
    final d = s * 0.39; // centre → tip
    final theta = math.acos(r / d);
    const down = math.pi / 2;
    final pin = Path()
      ..moveTo(c.dx + r * math.cos(down + theta), c.dy + r * math.sin(down + theta))
      ..arcTo(Rect.fromCircle(center: c, radius: r), down + theta,
          2 * math.pi - 2 * theta, false)
      ..lineTo(c.dx, c.dy + d)
      ..close();
    canvas.drawPath(pin, glyphPaint);

    // ── Lens (hole in the pin head)
    final lensR = s * 0.155;
    canvas.drawCircle(c, lensR, holePaint);

    // ── Return arrow inside the lens
    final arrowR = s * 0.083;
    final stroke = s * 0.034;
    final start = -math.pi / 2 - 0.55;
    const sweep = -1.55 * math.pi; // counter-clockwise = "back"
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: arrowR),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = inverted ? AppColors.primary : Colors.white,
    );
    // arrowhead at the arc end, pointing along the counter-clockwise tangent
    final end = start + sweep;
    final tip = Offset(c.dx + arrowR * math.cos(end), c.dy + arrowR * math.sin(end));
    final dir = Offset(math.sin(end), -math.cos(end)); // ccw tangent
    final normal = Offset(-dir.dy, dir.dx);
    final head = s * 0.058;
    final headPath = Path()
      ..moveTo(tip.dx + dir.dx * head * 1.05, tip.dy + dir.dy * head * 1.05)
      ..lineTo(tip.dx - dir.dx * head * 0.1 + normal.dx * head * 0.85,
          tip.dy - dir.dy * head * 0.1 + normal.dy * head * 0.85)
      ..lineTo(tip.dx - dir.dx * head * 0.1 - normal.dx * head * 0.85,
          tip.dy - dir.dy * head * 0.1 - normal.dy * head * 0.85)
      ..close();
    canvas.drawPath(
        headPath,
        Paint()
          ..color = inverted ? AppColors.primary : Colors.white
          ..strokeJoin = StrokeJoin.round);

    // ── AI sparkles
    _star(canvas, Offset(s * 0.79, s * 0.19), s * 0.105,
        Paint()..color = inverted ? AppColors.accent : _sparkle);
    _star(canvas, Offset(s * 0.885, s * 0.335), s * 0.048,
        Paint()..color = inverted ? AppColors.ai : Colors.white.withValues(alpha: 0.9));

    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final inner = r * 0.28;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final rad = i.isEven ? r : inner;
      final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant LogoPainter old) =>
      old.inverted != inverted ||
      old.background != background ||
      old.glyphScale != glyphScale ||
      old.squareTile != squareTile;
}
