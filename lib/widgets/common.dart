import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

void showSnack(BuildContext context, String message, {IconData? icon, Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(icon ?? Icons.check_circle_rounded, color: color ?? const Color(0xFF6EE7B7)),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ));
}

/// Item photo. Small sizes use the report's stored thumbnail; with [full] the
/// full-size photo [photoIndex] is loaded. Without photos it shows a
/// placeholder: category-coloured gradient with icon, decorative circles and a
/// swatch of the item's colour.
class ItemThumb extends StatelessWidget {
  final Report report;
  final double size;
  final double radius;
  final bool showSwatch;
  final int photoIndex;
  final bool full;

  const ItemThumb({
    super.key,
    required this.report,
    this.size = 72,
    this.radius = 16,
    this.showSwatch = true,
    this.photoIndex = 0,
    this.full = false,
  });

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.firebaseUser?.uid ?? '';
    final canSee = report.photosPublic || report.canView(uid);
    // Private thumbnails (found items, hidden lost photos) load for the owner
    // and approved viewers only.
    if (photoIndex == 0 && report.thumbnail == null && report.photoCount > 0 && canSee) {
      return FutureBuilder<Report>(
        future: ReportService.instance.withDetails(report),
        builder: (_, snap) => snap.data?.thumbnail == null
            ? _placeholder()
            : ItemThumb(
                report: snap.data!,
                size: size,
                radius: radius,
                showSwatch: showSwatch,
                full: full),
      );
    }
    if (!canSee) return _placeholder(locked: report.photoCount > 0);

    final thumb = photoIndex == 0 ? report.thumbnail : null;
    Widget image(Uint8List bytes) => ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.memory(bytes,
                fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => _placeholder()),
          ),
        );

    if (full && photoIndex < report.photoCount) {
      return FutureBuilder<Uint8List?>(
        future: ReportService.instance.photo(report.reportId, photoIndex),
        builder: (_, snap) => snap.data != null
            ? image(snap.data!)
            : (thumb != null ? image(thumb) : _placeholder()),
      );
    }
    return thumb != null ? image(thumb) : _placeholder();
  }

  /// [locked]: the item has photos the viewer isn't allowed to see yet.
  Widget _placeholder({bool locked = false}) {
    final cat = report.cat;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(gradient: AppGradients.of(cat.color)),
        child: LayoutBuilder(builder: (_, c) {
          final s = c.biggest.shortestSide.clamp(0, 600).toDouble();
          return Stack(
            children: [
              Positioned(
                right: -s * 0.25,
                top: -s * 0.25,
                child: _blob(s * 0.8, 0.16),
              ),
              Positioned(
                left: -s * 0.2,
                bottom: -s * 0.3,
                child: _blob(s * 0.7, 0.10),
              ),
              Center(
                child: Icon(cat.icon,
                    color: Colors.white.withValues(alpha: 0.95), size: s * 0.42),
              ),
              if (locked && s >= 40)
                Positioned(
                  right: s * 0.08,
                  bottom: s * 0.08,
                  child: Container(
                    padding: EdgeInsets.all((s * 0.04).clamp(3, 8).toDouble()),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.lock_rounded,
                        color: Colors.white, size: (s * 0.13).clamp(10, 26).toDouble()),
                  ),
                ),
              // The colour swatch would leak a hidden detail, so it's skipped when locked.
              if (showSwatch && !locked && s >= 48)
                Positioned(
                  left: s * 0.1,
                  bottom: s * 0.1,
                  child: Container(
                    width: (s * 0.16).clamp(0, 28).toDouble(),
                    height: (s * 0.16).clamp(0, 28).toDouble(),
                    decoration: BoxDecoration(
                      color: report.photoTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white, width: (s * 0.025).clamp(0, 4).toDouble()),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _blob(double d, double a) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: a),
        ),
      );
}

/// White rounded surface with a soft tinted shadow.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? shadowColor;
  final Color color;
  final Gradient? gradient;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.radius = 20,
    this.shadowColor,
    this.color = Colors.white,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadows.soft(shadowColor ?? AppColors.primary),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Full-width button with a gradient fill and glow.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient gradient;
  final bool loading;
  final double height;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.gradient = AppGradients.brand,
    this.loading = false,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final glowColor = (gradient as LinearGradient).colors.first;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled || loading ? 1 : 0.5,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: enabled ? AppShadows.glow(glowColor) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded square with tinted background and a coloured icon.
class IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool filled;

  const IconBox(this.icon, {super.key, required this.color, this.size = 40, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? null : color.withValues(alpha: 0.13),
        gradient: filled ? AppGradients.of(color) : null,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.52, color: filled ? Colors.white : color),
    );
  }
}

/// Initials avatar coloured from the name, with optional online dot.
class Avatar extends StatelessWidget {
  final String name;
  final double radius;
  final bool online;

  const Avatar(this.name, {super.key, this.radius = 22, this.online = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.forName(name);
    final initials =
        name.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(gradient: AppGradients.of(c), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(initials,
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: radius * 0.72)),
        ),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.6,
              height: radius * 0.6,
              decoration: BoxDecoration(
                color: AppColors.found,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class Pill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool solid;

  const Pill(this.label, {super.key, required this.color, this.icon, this.solid = false});

  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: solid ? null : color.withValues(alpha: 0.13),
        gradient: solid ? AppGradients.of(color) : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: TextStyle(
                  color: fg, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
        ],
      ),
    );
  }
}

class TypePill extends StatelessWidget {
  final ReportType type;
  final bool solid;
  const TypePill(this.type, {super.key, this.solid = true});

  @override
  Widget build(BuildContext context) =>
      Pill(type.label.toUpperCase(), color: type.color, solid: solid, icon: type.icon);
}

class StatusPill extends StatelessWidget {
  final ReportStatus status;
  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) =>
      Pill(status.label, color: status.color, icon: status.icon);
}

/// Card used in vertical lists of reports (my reports, search results).
class ReportCard extends StatelessWidget {
  final Report report;
  final VoidCallback? onTap;
  final bool showStatus;

  const ReportCard({super.key, required this.report, this.onTap, this.showStatus = false});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      shadowColor: report.cat.color,
      child: Column(
        children: [
          Row(
            children: [
              ItemThumb(report: report, size: 80),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TypePill(report.type),
                        const Spacer(),
                        Text(timeAgo(report.timestamp),
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(report.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place_rounded, size: 14, color: report.cat.color),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(report.locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      ],
                    ),
                    if (showStatus) ...[
                      const SizedBox(height: 8),
                      StatusPill(report.status),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (showStatus) ...[
            const SizedBox(height: 12),
            StatusTrack(status: report.status, compact: true),
          ],
        ],
      ),
    );
  }
}

/// Tall card for grids / horizontal carousels.
class ReportTile extends StatelessWidget {
  final Report report;
  final VoidCallback? onTap;
  final double? width;

  const ReportTile({super.key, required this.report, this.onTap, this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(8),
        shadowColor: report.cat.color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                      child: ItemThumb(report: report, size: double.infinity, radius: 14)),
                  Positioned(top: 8, left: 8, child: TypePill(report.type)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.place_rounded, size: 13, color: report.cat.color),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(report.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(timeAgo(report.timestamp),
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reported → Matched → Verified → Resolved progress track.
class StatusTrack extends StatelessWidget {
  final ReportStatus status;
  final bool compact;
  const StatusTrack({super.key, required this.status, this.compact = false});

  static const _labels = ['Reported', 'Matched', 'Verified', 'Resolved'];
  static const _colors = [AppColors.sky, AppColors.ai, AppColors.found, AppColors.teal];
  static const _icons = [
    Icons.edit_note_rounded,
    Icons.auto_awesome_rounded,
    Icons.verified_rounded,
    Icons.celebration_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final stage = status.stage;
    final dot = compact ? 18.0 : 30.0;
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: i <= stage ? AppGradients.of(_colors[i]) : null,
                  color: i <= stage ? null : AppColors.border,
                ),
                child: Icon(i <= stage ? _icons[i] : Icons.circle,
                    size: compact ? 10 : 16,
                    color: i <= stage ? Colors.white : Colors.white),
              ),
              if (!compact) ...[
                const SizedBox(height: 6),
                Text(_labels[i],
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: i <= stage ? _colors[i] : AppColors.textSecondary)),
              ],
            ],
          ),
          if (i < 3)
            Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsets.only(
                    left: 4, right: 4, bottom: compact ? 0 : 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: i < stage
                      ? LinearGradient(colors: [_colors[i], _colors[i + 1]])
                      : null,
                  color: i < stage ? null : AppColors.border,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Circular match-score badge.
class ScoreRing extends StatelessWidget {
  final double score;
  final double size;
  final Color? textColor;

  const ScoreRing({super.key, required this.score, this.size = 56, this.textColor});

  static Color colorFor(double s) =>
      s >= 0.8 ? AppColors.found : (s >= 0.6 ? AppColors.warning : AppColors.lost);

  static String labelFor(double s) =>
      s >= 0.8 ? 'Strong match' : (s >= 0.6 ? 'Possible match' : 'Weak match');

  @override
  Widget build(BuildContext context) {
    final c = colorFor(score);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: score,
            strokeWidth: size * 0.1,
            backgroundColor: c.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(c),
            strokeCap: StrokeCap.round,
          ),
          Center(
            child: Text(percent(score),
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.26,
                    color: textColor ?? c)),
          ),
        ],
      ),
    );
  }
}

/// Horizontal gradient bar for a single score factor.
class ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final String? weight;
  final IconData? icon;

  const ScoreBar({super.key, required this.label, required this.value, this.weight, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = ScoreRing.colorFor(value);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: c),
                const SizedBox(width: 6),
              ],
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (weight != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('×$weight',
                      style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700)),
                ),
              ],
              const Spacer(),
              Text(percent(value),
                  style: TextStyle(fontWeight: FontWeight.w900, color: c)),
            ],
          ),
          const SizedBox(height: 7),
          GradientBar(value: value, color: c, height: 9),
        ],
      ),
    );
  }
}

class GradientBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const GradientBar({super.key, required this.value, required this.color, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, c) => Stack(
        children: [
          Container(
            height: height,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(height),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Container(
              width: c.maxWidth * v,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [Color.lerp(color, Colors.white, 0.35)!, color]),
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final IconData? icon;
  final Color? iconColor;

  const SectionHeader(this.title,
      {super.key, this.action, this.onAction, this.icon, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: iconColor ?? AppColors.primary),
            const SizedBox(width: 8),
          ],
          Text(title,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
          const Spacer(),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(action!),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          IconBox(icon, color: color, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel showing AI-extracted characteristics.
class AiDataCard extends StatelessWidget {
  final AiExtractedData data;
  const AiDataCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: AppGradients.ai,
        boxShadow: AppShadows.soft(AppColors.ai),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.5),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFAF5FF), Color(0xFFFFF1F8)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      gradient: AppGradients.ai, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                const Text('AI-extracted characteristics',
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ai)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _tile('Category', data.category, Icons.category_rounded, AppColors.primary)),
                const SizedBox(width: 8),
                Expanded(child: _tile('Colour', data.color, Icons.palette_rounded, AppColors.accent)),
                const SizedBox(width: 8),
                Expanded(child: _tile('Brand', data.brand, Icons.sell_rounded, AppColors.sky)),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Distinguishing features',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in data.features)
                  Pill(f, color: AppColors.ai, icon: Icons.check_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(String k, String v, IconData icon, Color c) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: c),
            const SizedBox(height: 6),
            Text(k, style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            Text(v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      );
}

/// Colourful banner used for hints and notices.
class NoticeBanner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const NoticeBanner({super.key, required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          IconBox(icon, color: color, size: 36, filled: true),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color.lerp(color, Colors.black, 0.45),
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Color color;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0.04),
                ]),
              ),
              child: Icon(icon, size: 50, color: color),
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

/// Gradient page header with rounded bottom and decorative circles.
class GradientHeader extends StatelessWidget {
  final Widget child;
  final Gradient gradient;
  final EdgeInsetsGeometry padding;

  const GradientHeader({
    super.key,
    required this.child,
    this.gradient = AppGradients.brand,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 28),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: Stack(
          children: [
            Positioned(right: -60, top: -50, child: _circle(200, 0.10)),
            Positioned(left: -40, bottom: -70, child: _circle(160, 0.08)),
            Positioned(right: 80, bottom: -30, child: _circle(70, 0.10)),
            SafeArea(bottom: false, child: Padding(padding: padding, child: child)),
          ],
        ),
      ),
    );
  }

  Widget _circle(double d, double a) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );
}

/// Section of settings-style rows inside a SoftCard.
class MenuGroup extends StatelessWidget {
  final List<MenuItemData> items;
  const MenuGroup(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: IconBox(items[i].icon, color: items[i].color, size: 38),
              title: Text(items[i].title,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: items[i].destructive ? AppColors.danger : null)),
              subtitle: items[i].subtitle == null
                  ? null
                  : Text(items[i].subtitle!, style: const TextStyle(fontSize: 12)),
              trailing: items[i].trailing ??
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              onTap: items[i].onTap,
            ),
            if (i < items.length - 1) const Divider(indent: 70, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

class MenuItemData {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  const MenuItemData(this.icon, this.color, this.title,
      {this.subtitle, this.onTap, this.trailing, this.destructive = false});
}

/// Bottom sheet for flagging a listing (or a user) as spam/abuse.
/// The flag is stored in the `flags` collection for moderators.
Future<void> showFlagSheet(BuildContext context, {String reportId = '', String userId = ''}) {
  const reasons = [
    (Icons.campaign_rounded, AppColors.warning, 'Spam or advertisement'),
    (Icons.report_gmailerrorred_rounded, AppColors.lost, 'Fake or misleading report'),
    (Icons.block_rounded, AppColors.danger, 'Inappropriate content'),
    (Icons.gpp_maybe_rounded, AppColors.ai, 'Suspicious claim attempt'),
    (Icons.more_horiz_rounded, AppColors.textSecondary, 'Other'),
  ];
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text('Report this listing',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Our moderators review every flag within 24 hours.',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          for (final r in reasons)
            ListTile(
              leading: IconBox(r.$1, color: r.$2, size: 38),
              title: Text(r.$3, style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  await ReportService.instance
                      .flag(reason: r.$3, reportId: reportId, userId: userId);
                  if (!context.mounted) return;
                  showSnack(context, 'Thanks – the listing has been flagged for review.',
                      icon: Icons.flag_rounded, color: AppColors.warning);
                } catch (_) {
                  if (!context.mounted) return;
                  showSnack(context, 'Couldn’t send the flag. Try again later.',
                      icon: Icons.error_rounded, color: AppColors.lost);
                }
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
