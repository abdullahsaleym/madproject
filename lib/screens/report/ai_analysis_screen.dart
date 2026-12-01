import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/report_pipeline.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../matches/matches_screen.dart';

/// Runs and shows the two-stage AI pipeline:
/// upload → extract characteristics (Gemini) → compare → rank matches.
class AiAnalysisScreen extends StatefulWidget {
  final ReportDraft draft;

  const AiAnalysisScreen({super.key, required this.draft});

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    (Icons.photo_size_select_large_rounded, AppColors.sky, 'Preparing photos'),
    (Icons.document_scanner_rounded, AppColors.ai, 'Extracting characteristics with AI'),
    (Icons.compare_rounded, AppColors.accent, 'Comparing with existing reports'),
    (Icons.leaderboard_rounded, AppColors.found, 'Ranking potential matches'),
  ];

  int _step = 0;
  PipelineResult? _result;
  String? _error;
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  bool get _done => _result != null;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _step = 0;
    });
    if (!_spin.isAnimating) _spin.repeat();
    try {
      final result = await runReportPipeline(widget.draft, onStep: (s) {
        if (mounted) setState(() => _step = s.index);
      });
      if (!mounted) return;
      setState(() {
        _result = result;
        _step = _steps.length;
      });
      _spin.stop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyError(e));
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.draft.type;
    final isLost = type == ReportType.lost;
    final matches = _result?.newMatches ?? const <Match>[];
    final editing = widget.draft.original != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analysis'),
        automaticallyImplyLeading: false,
        actions: [
          if (_done || _error != null)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.pop(context),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: _done
                    ? Container(
                        key: const ValueKey('done'),
                        decoration: BoxDecoration(
                          gradient: AppGradients.found,
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.glow(AppColors.found),
                        ),
                        child: const Icon(Icons.check_rounded, size: 76, color: Colors.white),
                      )
                    : Stack(
                        key: const ValueKey('loading'),
                        alignment: Alignment.center,
                        children: [
                          RotationTransition(
                            turns: _spin,
                            child: Container(
                              width: 150,
                              height: 150,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(colors: [
                                  Color(0xFF5B4CF5),
                                  Color(0xFF9B4DFF),
                                  Color(0xFFEC4899),
                                  Color(0xFFFFA24D),
                                  Color(0xFF5B4CF5),
                                ]),
                              ),
                            ),
                          ),
                          Container(
                            width: 128,
                            height: 128,
                            decoration: const BoxDecoration(
                                color: AppColors.bg, shape: BoxShape.circle),
                          ),
                          AnimatedBuilder(
                            animation: _spin,
                            builder: (_, child) => Transform.scale(
                              scale: 1 + 0.08 * math.sin(_spin.value * 2 * math.pi * 2),
                              child: child,
                            ),
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                gradient: AppGradients.ai,
                                borderRadius: BorderRadius.circular(26),
                              ),
                              child: Icon(_steps[_step.clamp(0, 3)].$1,
                                  color: Colors.white, size: 40),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _error != null
                ? 'Something went wrong'
                : _done
                    ? (editing ? 'Report updated! ✨' : 'Report submitted! 🎉')
                    : 'Analysing your item…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            widget.draft.title.isEmpty ? 'Untitled item' : widget.draft.title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 24),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            child: Column(
              children: [for (var i = 0; i < _steps.length; i++) _stepRow(i)],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            NoticeBanner(icon: Icons.error_rounded, color: AppColors.lost, text: _error!),
            const SizedBox(height: 20),
            GradientButton(
              icon: Icons.refresh_rounded,
              onPressed: _run,
              label: 'Try again',
            ),
          ],
          if (_done) ...[
            const SizedBox(height: 18),
            AiDataCard(data: _result!.report.aiExtractedData),
            const SizedBox(height: 16),
            NoticeBanner(
              icon: isLost ? Icons.auto_awesome_rounded : Icons.notifications_active_rounded,
              color: AppColors.found,
              text: isLost
                  ? (matches.isEmpty
                      ? 'No similar found items yet. We’ll notify you the moment one is reported.'
                      : '${matches.length} potential match${matches.length == 1 ? '' : 'es'} found. '
                          'We’ll keep looking and notify you of new ones.')
                  : (matches.isEmpty
                      ? 'No matching lost reports yet. The owner will be alerted when they report it.'
                      : 'We notified ${matches.length} likely owner${matches.length == 1 ? '' : 's'}. '
                          'You’ll be alerted when someone verifies a claim.'),
            ),
            const SizedBox(height: 24),
            if (isLost)
              GradientButton(
                gradient: AppGradients.ai,
                icon: Icons.auto_awesome_rounded,
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => MatchesScreen(report: _result!.report)),
                ),
                label: 'View Potential Matches',
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.home_rounded),
              label: const Text('Back to Home'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepRow(int i) {
    final complete = i < _step;
    final active = i == _step && _error == null;
    final s = _steps[i];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: complete || active ? AppGradients.of(s.$2) : null,
              color: complete || active ? null : AppColors.border.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: complete
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                : active
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Icon(s.$1, color: AppColors.textSecondary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s.$3,
              style: TextStyle(
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: complete || active ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ),
          if (complete) Icon(Icons.check_circle_rounded, color: s.$2, size: 20),
        ],
      ),
    );
  }
}
