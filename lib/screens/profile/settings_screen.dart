import 'package:flutter/material.dart';

import '../../main.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../info/info_screens.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _matchAlerts = true;
  bool _chatAlerts = true;
  bool _expiryAlerts = true;
  bool _showOnBoard = true;
  double _threshold = 0.6;
  String _language = 'English';

  Widget _switch(bool v, ValueChanged<bool> on) =>
      Switch(value: v, onChanged: (x) => setState(() => on(x)));

  @override
  Widget build(BuildContext context) {
    final tColor = _threshold >= 0.8
        ? AppColors.found
        : (_threshold >= 0.6 ? AppColors.warning : AppColors.lost);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          _header('Push notifications'),
          MenuGroup([
            MenuItemData(Icons.auto_awesome_rounded, AppColors.ai, 'New potential matches',
                trailing: _switch(_matchAlerts, (x) => _matchAlerts = x)),
            MenuItemData(Icons.chat_bubble_rounded, AppColors.sky, 'Chat messages',
                trailing: _switch(_chatAlerts, (x) => _chatAlerts = x)),
            MenuItemData(Icons.hourglass_bottom_rounded, AppColors.warning,
                'Report expiry reminders',
                trailing: _switch(_expiryAlerts, (x) => _expiryAlerts = x)),
          ]),
          const SizedBox(height: 20),
          _header('Matching'),
          SoftCard(
            shadowColor: tColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconBox(Icons.tune_rounded, color: tColor, size: 38),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Alert threshold',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          Text('Notify me for matches above this score',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Text('${(_threshold * 100).round()}%',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900, color: tColor)),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: tColor,
                    thumbColor: tColor,
                    inactiveTrackColor: tColor.withValues(alpha: 0.15),
                  ),
                  child: Slider(
                    value: _threshold,
                    min: 0.4,
                    max: 0.9,
                    divisions: 5,
                    onChanged: (v) => setState(() => _threshold = v),
                  ),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('More alerts',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    Text('Only strong matches',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _header('Privacy & app'),
          MenuGroup([
            MenuItemData(Icons.public_rounded, AppColors.teal, 'Show my name on board',
                subtitle: 'Turn off to post anonymously by default',
                trailing: _switch(_showOnBoard, (x) => _showOnBoard = x)),
            MenuItemData(Icons.translate_rounded, AppColors.accent, 'Language',
                subtitle: _language, onTap: _pickLanguage),
            MenuItemData(Icons.privacy_tip_rounded, AppColors.found, 'Privacy policy',
                onTap: () => _push(const PrivacyPolicyScreen())),
          ]),
          const SizedBox(height: 20),
          _header('Account'),
          MenuGroup([
            MenuItemData(Icons.lock_reset_rounded, AppColors.primary, 'Change password',
                onTap: () => _push(const ChangePasswordScreen())),
            MenuItemData(Icons.delete_forever_rounded, AppColors.danger, 'Delete account',
                destructive: true, onTap: _confirmDelete),
          ]),
          const SizedBox(height: 24),
          const Center(
            child: Text('FindBack v1.0.0 · Made with 💜 at Bahria University',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void _pickLanguage() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final l in const ['English', 'اردو (Urdu)'])
              ListTile(
                leading: Icon(
                    _language == l ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: AppColors.accent),
                title: Text(l, style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  setState(() => _language = l);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const IconBox(Icons.warning_rounded,
            color: AppColors.danger, size: 56, filled: true),
        title: const Text('Delete account?'),
        content: const Text(
            'All your reports, matches and chats will be permanently removed. This cannot be undone.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger, minimumSize: const Size(100, 44)),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.instance.deleteAccount();
                if (!mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(Routes.login, (_) => false);
              } catch (e) {
                if (!mounted) return;
                showSnack(context, friendlyError(e),
                    icon: Icons.error_rounded, color: AppColors.danger);
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _header(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(t.toUpperCase(),
            style: const TextStyle(
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary)),
      );
}
