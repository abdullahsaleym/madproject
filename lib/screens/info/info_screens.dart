import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Shared layout for simple informational pages.
class _InfoScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final List<Widget> children;

  const _InfoScaffold({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            gradient: gradient,
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButton(color: Colors.white),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(icon, color: Colors.white, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 2),
                            Text(subtitle,
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88))),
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
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ],
      ),
    );
  }
}

class SafetyTipsScreen extends StatelessWidget {
  const SafetyTipsScreen({super.key});

  static const _tips = [
    (Icons.groups_rounded, AppColors.sky, 'Meet in public',
        'Choose busy campus spots like the cafeteria, library desk or security office.'),
    (Icons.wb_sunny_rounded, AppColors.amber, 'Daytime hand-backs',
        'Arrange returns during class hours when plenty of people are around.'),
    (Icons.password_rounded, AppColors.danger, 'Never share secrets',
        'No one needs your passwords, PINs or OTP codes to return an item.'),
    (Icons.verified_user_rounded, AppColors.found, 'Trust verification',
        'Only chat with people who passed the ownership question in the app.'),
    (Icons.payments_rounded, AppColors.ai, 'No rewards upfront',
        'Don’t send money before you have your item back in your hands.'),
    (Icons.flag_rounded, AppColors.lost, 'Report anything odd',
        'Use the flag button on listings or chats – moderators review every report.'),
  ];

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Safety tips',
      subtitle: 'Hand-backs that feel safe for everyone',
      icon: Icons.shield_rounded,
      gradient: AppGradients.sunny,
      children: [
        for (final t in _tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SoftCard(
              shadowColor: t.$2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBox(t.$1, color: t.$2, size: 46, filled: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.$3,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(t.$4,
                            style: const TextStyle(
                                color: AppColors.textSecondary, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        const NoticeBanner(
          icon: Icons.local_police_rounded,
          color: AppColors.primary,
          text: 'Campus security: Ext. 1122 · Valuable items can also be dropped at the security office.',
        ),
      ],
    );
  }
}

class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  static const _faq = [
    (AppColors.ai, 'How does AI matching work?',
        'When you submit a report, our AI reads your photos and description to extract the category, colour, brand and distinguishing features. It then compares them with reports of the opposite type and ranks matches by a weighted similarity score.'),
    (AppColors.found, 'Why do I need to answer a question?',
        'Finders set a private question only the real owner can answer. This stops people from claiming items that aren’t theirs. Contact details unlock only after a correct answer.'),
    (AppColors.lost, 'How long do reports stay active?',
        'Reports auto-expire after 30 days. You’ll get a reminder 3 days before so you can renew it if the item is still missing.'),
    (AppColors.sky, 'Can I edit a report after posting?',
        'Yes – open the report from “My Reports” and tap Edit. Matching re-runs automatically with your changes.'),
    (AppColors.amber, 'What if I answer wrongly?',
        'You get 3 attempts. After that, a manual review is requested and a moderator will contact you.'),
    (AppColors.accent, 'Is my data private?',
        'Your email and phone are never shown publicly. Only verified owners and finders can chat with each other.'),
  ];

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Help & FAQ',
      subtitle: 'Answers to common questions',
      icon: Icons.support_agent_rounded,
      gradient: AppGradients.ocean,
      children: [
        for (final f in _faq)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              padding: EdgeInsets.zero,
              shadowColor: f.$1,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  shape: const RoundedRectangleBorder(),
                  leading: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: f.$1, shape: BoxShape.circle),
                  ),
                  iconColor: f.$1,
                  title: Text(f.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Text(f.$3,
                        style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        GradientButton(
          label: 'Contact support',
          icon: Icons.mail_rounded,
          gradient: AppGradients.ocean,
          onPressed: () => showSnack(context, 'Support request sent – we’ll reply by email.'),
        ),
      ],
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = [
    (Icons.dataset_rounded, AppColors.primary, 'What we collect',
        'Your name, university email, the reports you submit (photos, description, location label and time) and messages in verified chats.'),
    (Icons.auto_awesome_rounded, AppColors.ai, 'How AI uses your photos',
        'Photos are analysed only to extract item characteristics for matching. They are not used for advertising.'),
    (Icons.visibility_off_rounded, AppColors.found, 'What others can see',
        'Other users see item photos, titles, descriptions and approximate locations – never your email or phone until ownership is verified.'),
    (Icons.delete_sweep_rounded, AppColors.lost, 'Retention',
        'Reports expire after 30 days. You can delete your account and all associated data at any time from Settings.'),
  ];

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Privacy policy',
      subtitle: 'Last updated 1 Nov 2026',
      icon: Icons.privacy_tip_rounded,
      gradient: AppGradients.found,
      children: [
        for (final s in _sections)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SoftCard(
              shadowColor: s.$2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBox(s.$1, color: s.$2, size: 36),
                      const SizedBox(width: 10),
                      Text(s.$3,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(s.$4,
                      style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.changePassword(_current.text, _new.text);
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, 'Password updated successfully.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showSnack(context, friendlyError(e), icon: Icons.error_rounded, color: AppColors.lost);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Change password',
      subtitle: 'Keep your account secure',
      icon: Icons.lock_reset_rounded,
      gradient: AppGradients.brand,
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _current,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Current password', prefixIcon: Icon(Icons.lock_rounded)),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _new,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'New password', prefixIcon: Icon(Icons.key_rounded)),
                validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                    prefixIcon: Icon(Icons.key_rounded)),
                validator: (v) => v != _new.text ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: 16),
              const NoticeBanner(
                icon: Icons.tips_and_updates_rounded,
                color: AppColors.sky,
                text: 'Use at least 10 characters with a mix of letters, numbers and symbols.',
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: 'Update password',
                icon: Icons.check_rounded,
                loading: _loading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
