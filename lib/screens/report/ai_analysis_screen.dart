import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../matches/matches_screen.dart';

/// Shows the two-stage AI pipeline: characteristic extraction → match scoring.
class AiAnalysisScreen extends StatefulWidget {
  final ReportType type;
  final String title;
  final String category;
  final String location;

  const AiAnalysisScreen({
    super.key,
    required this.type,
    required this.title,
    required this.category,
    required this.location,
  });

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    (Icons.cloud_upload_rounded, AppColors.sky, 'Uploading photos'),
    (Icons.document_scanner_rounded, AppColors.ai, 'Extracting characteristics with AI'),
    (Icons.compare_rounded, AppColors.accent, 'Comparing with existing reports'),
    (Icons.leaderboard_rounded, AppColors.found, 'Ranking potential matches'),
  ];

  int _step = 0;
  Timer? _timer;
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  bool get _done => _step >= _steps.length;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1000), (t) {
      setState(() => _step++);
      if (_done) {
        t.cancel();
        _spin.stop();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final extracted = AiExtractedData(
      category: widget.category,
      color: 'Black',
      brand: 'JanSport',
      features: const ['Red keychain', 'Laptop sleeve', 'Tear at bottom'],
    );
    final isLost = widget.type == ReportType.lost;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Analysis'),
        automaticallyImplyLeading: false,
        actions: [
          if (_done)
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
            _done ? 'Report submitted! 🎉' : 'Analysing your item…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            widget.title.isEmpty ? 'Untitled item' : widget.title,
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
          if (_done) ...[
            const SizedBox(height: 18),
            AiDataCard(data: extracted),
            const SizedBox(height: 16),
            NoticeBanner(
              icon: isLost ? Icons.auto_awesome_rounded : Icons.notifications_active_rounded,
              color: AppColors.found,
              text: isLost
                  ? '${MockData.matches.length} potential matches found. We’ll keep looking and notify you of new ones.'
                  : 'We’ll notify likely owners. You’ll be alerted when someone claims it.',
            ),
            const SizedBox(height: 24),
            if (isLost)
              GradientButton(
                gradient: AppGradients.ai,
                icon: Icons.auto_awesome_rounded,
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => MatchesScreen(report: MockData.lostBackpack)),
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
    final active = i == _step;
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
