import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _sent = false;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_email.text.contains('@')) {
      showSnack(context, 'Enter a valid email address.',
          icon: Icons.error_rounded, color: AppColors.lost);
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                gradient: _sent ? AppGradients.found : AppGradients.sunny,
                borderRadius: BorderRadius.circular(34),
                boxShadow:
                    AppShadows.glow(_sent ? AppColors.found : AppColors.warning),
              ),
              child: Icon(_sent ? Icons.mark_email_read_rounded : Icons.lock_reset_rounded,
                  size: 56, color: Colors.white),
            ),
          ),
          const SizedBox(height: 28),
          Text(_sent ? 'Check your inbox' : 'Forgot password?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            _sent
                ? 'We sent a reset link to ${_email.text}. Check your spam folder if you don’t see it.'
                : 'No worries! Enter your university email and we’ll send you a reset link.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),
          if (!_sent) ...[
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'University email',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Send reset link',
              icon: Icons.send_rounded,
              gradient: AppGradients.sunny,
              loading: _loading,
              onPressed: _send,
            ),
          ] else ...[
            GradientButton(
              label: 'Back to sign in',
              icon: Icons.arrow_back_rounded,
              gradient: AppGradients.found,
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() {
                _sent = false;
                _loading = false;
              }),
              child: const Text('Didn’t get it? Resend'),
            ),
          ],
        ],
      ),
    );
  }
}
