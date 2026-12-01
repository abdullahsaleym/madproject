import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/match_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

enum _State { asking, checking, success, failed }

/// Ownership verification: claimant must answer the finder's question
/// before contact details / chat are unlocked.
class VerificationScreen extends StatefulWidget {
  final Match match;
  const VerificationScreen({super.key, required this.match});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  static const _maxAttempts = MatchService.maxAttempts;
  final _answer = TextEditingController();
  _State _state = _State.asking;
  late int _attemptsLeft = _maxAttempts - widget.match.attempts;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_attemptsLeft <= 0) _state = _State.failed;
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_answer.text.trim().isEmpty) return;
    setState(() {
      _state = _State.checking;
      _error = null;
    });
    try {
      await MatchService.instance.answer(widget.match, _answer.text);
      if (!mounted) return;
      setState(() => _state = _State.success);
    } on WrongAnswer catch (w) {
      if (!mounted) return;
      setState(() {
        _attemptsLeft = w.attemptsLeft;
        _state = _State.failed;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _state = _State.asking;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify Ownership')),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _state == _State.success ? _success(context) : _form(context),
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final checking = _state == _State.checking;
    final failed = _state == _State.failed;
    final locked = _attemptsLeft <= 0;

    return ListView(
      key: const ValueKey('form'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Center(
          child: Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              gradient: failed ? AppGradients.lost : AppGradients.brand,
              borderRadius: BorderRadius.circular(32),
              boxShadow: AppShadows.glow(failed ? AppColors.lost : AppColors.primary),
            ),
            child: Icon(failed ? Icons.gpp_maybe_rounded : Icons.verified_user_rounded,
                size: 54, color: Colors.white),
          ),
        ),
        const SizedBox(height: 20),
        Text('Prove it’s yours',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        const Text(
          'The finder set a question only the real owner can answer.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        SoftCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ItemThumb(report: widget.match.foundReport, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.match.foundReport.title,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(widget.match.foundReport.locationLabel,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              ScoreRing(score: widget.match.finalScore, size: 44),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEEF0FF), Color(0xFFF7EEFF)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.help_rounded, color: AppColors.primary, size: 18),
                  SizedBox(width: 6),
                  Text('FINDER’S QUESTION',
                      style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 10),
              Text(widget.match.verificationQuestion,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _answer,
          enabled: !checking && !locked,
          decoration: InputDecoration(
            hintText: 'Type your answer',
            prefixIcon: const Icon(Icons.edit_rounded),
            errorText: _error ??
                (failed
                    ? (locked
                        ? 'Too many attempts. Please contact the finder through campus security.'
                        : 'That doesn’t match. Try again.')
                    : null),
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Attempts',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(width: 8),
            for (var i = 0; i < _maxAttempts; i++)
              Container(
                margin: const EdgeInsets.only(right: 4),
                width: 22,
                height: 6,
                decoration: BoxDecoration(
                  color: i < _attemptsLeft ? AppColors.found : AppColors.lost,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            const Spacer(),
            Text('$_attemptsLeft left', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 24),
        GradientButton(
          onPressed: locked ? null : _submit,
          loading: checking,
          icon: Icons.send_rounded,
          label: 'Submit Answer',
        ),
      ],
    );
  }

  Widget _success(BuildContext context) {
    const confetti = [
      (AppColors.accent, -120.0, -40.0, 14.0),
      (AppColors.amber, 110.0, -60.0, 10.0),
      (AppColors.sky, -90.0, 70.0, 9.0),
      (AppColors.ai, 120.0, 50.0, 12.0),
      (AppColors.lost, 0.0, -110.0, 8.0),
      (AppColors.teal, -40.0, 110.0, 10.0),
    ];
    return Padding(
      key: const ValueKey('success'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          SizedBox(
            width: 280,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final c in confetti)
                  Transform.translate(
                    offset: Offset(c.$2, c.$3),
                    child: Container(
                      width: c.$4,
                      height: c.$4,
                      decoration: BoxDecoration(color: c.$1, shape: BoxShape.circle),
                    ),
                  ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      gradient: AppGradients.found,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.glow(AppColors.found),
                    ),
                    child: const Icon(Icons.verified_rounded, size: 76, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          Text('Answer accepted!', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
            'The finder will now review your claim. You’ll get a notification and the '
            'chat opens as soon as they approve.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 24),
          const SoftCard(
            padding: EdgeInsets.all(14),
            shadowColor: AppColors.warning,
            child: Row(
              children: [
                IconBox(Icons.hourglass_top_rounded, color: AppColors.warning, size: 44),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your lost report is now visible to the finder so they can check '
                    'it really is yours.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          GradientButton(
            gradient: AppGradients.found,
            onPressed: () => Navigator.pop(context),
            icon: Icons.check_rounded,
            label: 'Done',
          ),
        ],
      ),
    );
  }
}
