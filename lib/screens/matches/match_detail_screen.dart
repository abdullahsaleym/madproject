import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/match_service.dart';
import '../../services/matching.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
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
    'Location': Icons.place_rounded,
    'Time': Icons.schedule_rounded,
  };

  @override
  Widget build(BuildContext context) {
    // Follow the claim live (answered → approved/declined by the finder).
    return StreamBuilder<Match?>(
      stream: MatchService.instance.watch(match.matchId),
      initialData: match,
      builder: (context, snap) => _build(context, snap.data ?? match),
    );
  }

  Widget _build(BuildContext context, Match match) {
    final lost = match.lostReport;
    final found = match.foundReport;
    final kindNote = switch (lost.cat.kind) {
      ItemKind.distinctive =>
        'Weighted for visually distinctive items – appearance counts most.',
      ItemKind.lookalike =>
        'Weighted for look-alike items – place and time count as much as appearance.',
      ItemKind.generic =>
        'Weighted for generic items – description, place and time count most.',
    };
    final weights = {
      for (final e in MatchScorer.weightsFor(lost.cat).entries)
        e.key: e.value.toStringAsFixed(2),
    };
    final c = ScoreRing.colorFor(match.finalScore);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Details'),
        actions: [
          IconButton(
            tooltip: 'Flag listing',
            icon: const Icon(Icons.flag_rounded, color: AppColors.lost),
            onPressed: () => showFlagSheet(context, reportId: found.reportId),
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
                          Text(kindNote, style: Theme.of(context).textTheme.bodySmall),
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
          // The found item's features would hint at the verification answer,
          // so they only show once the finder has approved the claim.
          if (!match.approved)
            const NoticeBanner(
              icon: Icons.lock_rounded,
              color: AppColors.ai,
              text: 'The found item’s photos and details stay hidden until the finder approves '
                  'your claim – so nobody can copy them to make a fake claim.',
            )
          else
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
          if (match.status == MatchStatus.pending) ...[
            const NoticeBanner(
              icon: Icons.lock_rounded,
              color: AppColors.primary,
              text:
                  'Contact details stay hidden until you answer the finder’s verification question.',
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
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                try {
                  await MatchService.instance.dismiss(match);
                  messenger.showSnackBar(const SnackBar(
                      content: Text('Match dismissed. We’ll keep looking.')));
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
                }
              },
              icon: const Icon(Icons.close_rounded, color: AppColors.lost),
              label: const Text('Not my item'),
            ),
          ] else if (match.status == MatchStatus.answered) ...[
            const NoticeBanner(
              icon: Icons.hourglass_top_rounded,
              color: AppColors.warning,
              text: 'Your answer was correct. The finder is now reviewing your claim – '
                  'you’ll be notified and the chat opens when they approve.',
            ),
          ] else if (match.status == MatchStatus.declined) ...[
            const NoticeBanner(
              icon: Icons.block_rounded,
              color: AppColors.lost,
              text: 'The finder didn’t confirm this claim. If you think that’s a mistake, '
                  'contact campus security.',
            ),
          ] else ...[
            NoticeBanner(
              icon: Icons.verified_rounded,
              color: AppColors.found,
              text: match.status == MatchStatus.resolved
                  ? 'This item has been returned. 🎉'
                  : 'Claim approved – chat with the finder to arrange the hand-back.',
            ),
            const SizedBox(height: 22),
            GradientButton(
              gradient: AppGradients.found,
              onPressed: () async {
                final thread = await ChatService.instance.openForMatch(match);
                if (!context.mounted) return;
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ChatScreen(thread: thread)));
              },
              icon: Icons.chat_bubble_rounded,
              label: 'Open Chat',
            ),
          ],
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
                    child: ItemThumb(report: report, size: double.infinity, radius: 14, full: true)),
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
