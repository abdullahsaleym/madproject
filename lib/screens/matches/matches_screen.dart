import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/match_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'match_detail_screen.dart';

/// Ranked list of likely matches for one of the user's reports.
class MatchesScreen extends StatefulWidget {
  final Report report;
  const MatchesScreen({super.key, required this.report});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  double _min = 0;
  late final Stream<List<Match>> _stream =
      MatchService.instance.forLostReport(widget.report.reportId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Match>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.error_rounded,
              title: 'Couldn’t load matches',
              message: friendlyError(snap.error!),
              color: AppColors.lost,
            ),
          );
        }
        return _build(context, snap.data, loading: !snap.hasData);
      },
    );
  }

  Widget _build(BuildContext context, List<Match>? data, {required bool loading}) {
    final report = widget.report;
    final all = data ?? const <Match>[];
    final matches = all.where((m) => m.finalScore >= _min).toList();

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            gradient: AppGradients.ai,
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButton(color: Colors.white),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Potential Matches',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded,
                              size: 15, color: Color(0xFFFFE27A)),
                          const SizedBox(width: 6),
                          Text('${all.length} matches ranked by AI similarity',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            ItemThumb(report: report, size: 52, radius: 14),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Your ${report.type.label.toLowerCase()} report',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white.withValues(alpha: 0.85))),
                                  const SizedBox(height: 2),
                                  Text(report.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _filter('All', 0, AppColors.primary),
                    _filter('Strong', 0.8, AppColors.found),
                    _filter('Possible+', 0.6, AppColors.warning),
                  ],
                ),
                const SizedBox(height: 16),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (matches.isEmpty)
                  const EmptyState(
                    icon: Icons.manage_search_rounded,
                    title: 'No matches at this level',
                    message: 'We’ll notify you as soon as a similar found item is reported.',
                    color: AppColors.ai,
                  ),
                for (var i = 0; i < matches.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _MatchCard(match: matches[i], rank: all.indexOf(matches[i]) + 1),
                  ),
                const SizedBox(height: 4),
                const NoticeBanner(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.sky,
                  text: 'Matching keeps running in the background – new found items are checked automatically.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filter(String label, double min, Color c) {
    final sel = _min == min;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _min = min),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            gradient: sel ? AppGradients.of(c) : null,
            color: sel ? null : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: sel ? Colors.transparent : AppColors.border),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sel ? Colors.white : AppColors.textSecondary)),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final Match match;
  final int rank;
  const _MatchCard({required this.match, required this.rank});

  @override
  Widget build(BuildContext context) {
    final f = match.foundReport;
    final c = ScoreRing.colorFor(match.finalScore);

    return SoftCard(
      shadowColor: c,
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => MatchDetailScreen(match: match))),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ItemThumb(report: f, size: 72),
                  Positioned(
                    top: -6,
                    left: -6,
                    child: Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: rank == 1 ? AppGradients.sunny : AppGradients.of(c),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text('$rank',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    match.status == MatchStatus.pending
                        ? Pill(ScoreRing.labelFor(match.finalScore),
                            color: c, icon: Icons.bolt_rounded)
                        : const Pill('Verified',
                            color: AppColors.found, icon: Icons.verified_rounded),
                    const SizedBox(height: 6),
                    Text(f.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.place_rounded, size: 13, color: f.cat.color),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                              match.approved
                                  ? '${f.locationLabel} · ${f.aiExtractedData.color}'
                                  : f.locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ScoreRing(score: match.finalScore, size: 60),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                for (final e in match.scoreBreakdown.entries.take(4))
                  Expanded(child: _MiniFactor(label: e.key, value: e.value)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniFactor extends StatelessWidget {
  final String label;
  final double value;
  const _MiniFactor({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = ScoreRing.colorFor(value);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
              ),
              Text('${(value * 100).round()}',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: c)),
            ],
          ),
          const SizedBox(height: 5),
          GradientBar(value: value, color: c, height: 6),
        ],
      ),
    );
  }
}
