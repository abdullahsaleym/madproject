import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../verification/verification_screen.dart';

/// Side-by-side comparison with an explainable score breakdown.
class MatchDetailScreen extends StatelessWidget {
  final Match match;
  const MatchDetailScreen({super.key, required this.match});

  static const _factorIcons = {
    'Category': Icons.category_rounded,
    'Color': Icons.palette_rounded,
    'Brand': Icons.sell_rounded,
    'Features': Icons.fingerprint_rounded,
    'Description': Icons.notes_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final lost = match.lostReport;
    final found = match.foundReport;
    final distinctive = lost.cat.distinctive;
    final weights = distinctive
        ? const {
            'Category': '0.20',
            'Color': '0.20',
            'Brand': '0.20',
            'Features': '0.25',
            'Description': '0.15'
          }
        : const {
            'Category': '0.25',
            'Color': '0.10',
            'Brand': '0.10',
            'Features': '0.15',
            'Description': '0.40'
          };
    final c = ScoreRing.colorFor(match.finalScore);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Details'),
        actions: [
          IconButton(
            tooltip: 'Flag listing',
            icon: const Icon(Icons.flag_rounded, color: AppColors.lost),
            onPressed: () => showFlagSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _Side(report: lost, caption: 'Your report')),
                  const SizedBox(width: 14),
                  Expanded(child: _Side(report: found, caption: 'Found item')),
                ],
              ),
              Positioned(
                top: 60,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: AppGradients.ai,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: AppShadows.glow(AppColors.ai),
                  ),
                  child: const Icon(Icons.compare_arrows_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SoftCard(
            shadowColor: c,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ScoreRing(score: match.finalScore, size: 84),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Pill(ScoreRing.labelFor(match.finalScore),
                              color: c, solid: true, icon: Icons.bolt_rounded),
                          const SizedBox(height: 8),
                          const Text('Overall match score',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                            distinctive
                                ? 'Weighted for visually distinctive items – photo features count more.'
                                : 'Weighted for generic items – description, place and time count more.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(Icons.psychology_alt_rounded, color: AppColors.ai, size: 20),
                    SizedBox(width: 6),
                    Text('Why this match?', style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 6),
                for (final e in match.scoreBreakdown.entries)
                  ScoreBar(
                    label: e.key,
                    value: e.value,
                    weight: weights[e.key],
                    icon: _factorIcons[e.key],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Shared features',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final f in found.aiExtractedData.features)
                      Pill(f,
                          color: lost.aiExtractedData.features.contains(f)
                              ? AppColors.found
                              : AppColors.textSecondary,
                          icon: lost.aiExtractedData.features.contains(f)
                              ? Icons.check_rounded
                              : Icons.remove_rounded),
                    Pill(found.aiExtractedData.color,
                        color: found.aiExtractedData.color == lost.aiExtractedData.color
                            ? AppColors.found
                            : AppColors.warning,
                        icon: Icons.palette_rounded),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const NoticeBanner(
            icon: Icons.lock_rounded,
            color: AppColors.primary,
            text: 'Contact details stay hidden until you answer the finder’s verification question.',
          ),
          const SizedBox(height: 22),
          GradientButton(
            gradient: AppGradients.found,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => VerificationScreen(match: match)),
            ),
            icon: Icons.verified_user_rounded,
            label: 'Claim & Verify Ownership',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              showSnack(context, 'Match dismissed. We’ll keep looking.',
                  icon: Icons.search_rounded, color: AppColors.sky);
            },
            icon: const Icon(Icons.close_rounded, color: AppColors.lost),
            label: const Text('Not my item'),
          ),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  final Report report;
  final String caption;
  const _Side({required this.report, required this.caption});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(8),
      shadowColor: report.type.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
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
                Text(caption,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: report.type.color)),
                const SizedBox(height: 2),
                Text(report.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, height: 1.25)),
                const SizedBox(height: 6),
                _meta(Icons.place_rounded, report.locationLabel),
                _meta(Icons.schedule_rounded, timeAgo(report.timestamp)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(icon, size: 12, color: AppColors.textSecondary),
            const SizedBox(width: 3),
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ),
          ],
        ),
      );
}
