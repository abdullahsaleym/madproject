import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/match_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';

/// Finder's review of a claim: the claimant answered the question correctly,
/// now the finder compares the claimant's own lost report with the item in
/// hand and approves (chat opens) or declines.
class ClaimReviewScreen extends StatefulWidget {
  final Match match;
  const ClaimReviewScreen({super.key, required this.match});

  @override
  State<ClaimReviewScreen> createState() => _ClaimReviewScreenState();
}

class _ClaimReviewScreenState extends State<ClaimReviewScreen> {
  late final Stream<Match?> _live = MatchService.instance.watch(widget.match.matchId);
  bool _busy = false;

  Future<void> _approve(Match m) async {
    setState(() => _busy = true);
    try {
      final thread = await MatchService.instance.approve(m);
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => ChatScreen(thread: thread)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
    }
  }

  Future<void> _decline(Match m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const IconBox(Icons.block_rounded, color: AppColors.lost, size: 56, filled: true),
        title: const Text('Decline this claim?'),
        content: const Text('The claimant will be told you didn’t confirm it.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.lost, minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await MatchService.instance.decline(m);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, 'Claim declined.', icon: Icons.block_rounded, color: AppColors.lost);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Match?>(
      stream: _live,
      initialData: widget.match,
      builder: (context, snap) => _build(context, snap.data ?? widget.match),
    );
  }

  Widget _build(BuildContext context, Match m) {
    final claim = m.lostReport;
    final found = m.foundReport;
    return Scaffold(
      appBar: AppBar(title: const Text('Review Claim')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          NoticeBanner(
            icon: Icons.fact_check_rounded,
            color: AppColors.primary,
            text: 'Someone claims your found “${found.title}”. Compare their lost report '
                'with the item you have before approving.',
          ),
          const SizedBox(height: 16),
          SoftCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Avatar(claim.displayName, radius: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('${claim.displayName}’s lost report',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    ScoreRing(score: m.finalScore, size: 44),
                  ],
                ),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ItemThumb(
                      report: claim, size: double.infinity, radius: 14, full: true),
                ),
                const SizedBox(height: 12),
                Text(claim.title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(claim.description.isEmpty ? 'No description' : claim.description,
                    style: const TextStyle(color: AppColors.textSecondary, height: 1.45)),
                const SizedBox(height: 10),
                InfoRow(
                    icon: Icons.place_rounded,
                    color: AppColors.lost,
                    label: 'Lost at',
                    value: claim.locationLabel),
                InfoRow(
                    icon: Icons.event_rounded,
                    color: AppColors.sky,
                    label: 'Lost on',
                    value: formatDateTime(claim.timestamp)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('YOUR QUESTION',
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary)),
                const SizedBox(height: 6),
                Text(m.verificationQuestion,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 12),
                const Text('THEIR ANSWER',
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                        color: AppColors.found)),
                const SizedBox(height: 6),
                Text(m.claimAnswer.isEmpty ? '—' : m.claimAnswer,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (m.status == MatchStatus.answered) ...[
            GradientButton(
              gradient: AppGradients.found,
              loading: _busy,
              onPressed: () => _approve(m),
              icon: Icons.verified_rounded,
              label: 'Approve & open chat',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _decline(m),
              icon: const Icon(Icons.block_rounded, color: AppColors.lost),
              label: const Text('Decline claim'),
            ),
          ] else
            NoticeBanner(
              icon: m.approved ? Icons.verified_rounded : Icons.info_rounded,
              color: m.approved ? AppColors.found : AppColors.textSecondary,
              text: switch (m.status) {
                MatchStatus.verified => 'You approved this claim. Continue in Chats.',
                MatchStatus.resolved => 'This item has been returned. 🎉',
                MatchStatus.declined => 'You declined this claim.',
                _ => 'Waiting for the claimant to answer your question.',
              },
            ),
        ],
      ),
    );
  }
}
