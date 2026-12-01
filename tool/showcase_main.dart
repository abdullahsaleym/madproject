// Showcase entry point: opens any FindBack screen directly by URL fragment,
// e.g. http://localhost:8086/#/matches – used to capture documentation
// screenshots. Not part of the shipped app.
//
// Build: flutter build web -t tool/showcase_main.dart -o build/showcase
import 'package:findback/data/mock_data.dart';
import 'package:findback/models/models.dart';
import 'package:findback/screens/auth/forgot_password_screen.dart';
import 'package:findback/screens/auth/login_screen.dart';
import 'package:findback/screens/auth/register_screen.dart';
import 'package:findback/screens/browse/browse_screen.dart';
import 'package:findback/screens/chat/chat_screen.dart';
import 'package:findback/screens/info/info_screens.dart';
import 'package:findback/screens/matches/match_detail_screen.dart';
import 'package:findback/screens/matches/matches_screen.dart';
import 'package:findback/screens/notifications/notifications_screen.dart';
import 'package:findback/screens/onboarding_screen.dart';
import 'package:findback/screens/profile/edit_profile_screen.dart';
import 'package:findback/screens/profile/settings_screen.dart';
import 'package:findback/screens/report/ai_analysis_screen.dart';
import 'package:findback/screens/report/report_form_screen.dart';
import 'package:findback/screens/reports/report_detail_screen.dart';
import 'package:findback/screens/shell/main_shell.dart';
import 'package:findback/screens/splash_screen.dart';
import 'package:findback/screens/verification/verification_screen.dart';
import 'package:findback/theme/app_theme.dart';
import 'package:findback/widgets/common.dart';
import 'package:flutter/material.dart';

void main() => runApp(const ShowcaseApp());

class ShowcaseApp extends StatelessWidget {
  const ShowcaseApp({super.key});

  static final Map<String, WidgetBuilder> screens = {
    '/splash': (_) => const _NoNav(SplashScreen()),
    '/onboarding': (_) => const OnboardingScreen(),
    '/login': (_) => const LoginScreen(),
    '/register': (_) => const RegisterScreen(),
    '/forgot': (_) => const ForgotPasswordScreen(),
    '/home': (_) => const MainShell(),
    '/reports': (_) => const MainShell(initialIndex: 1),
    '/chats': (_) => const MainShell(initialIndex: 2),
    '/profile': (_) => const MainShell(initialIndex: 3),
    '/sheet': (_) => _WithSheet(const MainShell(), (c) => showReportTypeSheet(c)),
    '/browse': (_) => const BrowseScreen(),
    '/form-lost': (_) => const ReportFormScreen(type: ReportType.lost),
    '/form-found': (_) => const ReportFormScreen(type: ReportType.found),
    '/edit': (_) => ReportFormScreen(type: ReportType.lost, initial: MockData.lostBackpack),
    '/analysis': (_) => const AiAnalysisScreen(
        type: ReportType.lost,
        title: 'Black JanSport backpack',
        category: 'Backpack',
        location: 'University Cafeteria'),
    '/matches': (_) => MatchesScreen(report: MockData.lostBackpack),
    '/match': (_) => MatchDetailScreen(match: MockData.matches.first),
    '/verify': (_) => VerificationScreen(match: MockData.matches.first),
    '/detail-mine': (_) => ReportDetailScreen(report: MockData.lostBackpack, isMine: true),
    '/detail': (_) => ReportDetailScreen(report: MockData.foundPhone),
    '/flag': (_) => _WithSheet(
        ReportDetailScreen(report: MockData.foundPhone), (c) => showFlagSheet(c)),
    '/chat': (_) => ChatScreen(thread: MockData.chats.first),
    '/notifications': (_) => const NotificationsScreen(),
    '/edit-profile': (_) => const EditProfileScreen(),
    '/settings': (_) => const SettingsScreen(),
    '/safety': (_) => const SafetyTipsScreen(),
    '/faq': (_) => const HelpFaqScreen(),
    '/privacy': (_) => const PrivacyPolicyScreen(),
    '/password': (_) => const ChangePasswordScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FindBack Showcase',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/home',
      onGenerateRoute: (s) => MaterialPageRoute(
        settings: s,
        builder: screens[s.name] ?? screens['/home']!,
      ),
    );
  }
}

/// Keeps the splash on screen (its timer would otherwise navigate away).
class _NoNav extends StatelessWidget {
  final Widget child;
  const _NoNav(this.child);

  @override
  Widget build(BuildContext context) => Navigator(
        onGenerateRoute: (s) => MaterialPageRoute(
          builder: (_) => child,
        ),
      );
}

/// Shows [child] and opens a bottom sheet on top of it after the first frame.
class _WithSheet extends StatefulWidget {
  final Widget child;
  final void Function(BuildContext) open;
  const _WithSheet(this.child, this.open);

  @override
  State<_WithSheet> createState() => _WithSheetState();
}

class _WithSheetState extends State<_WithSheet> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 600), () {
        final ctx = _key.currentContext;
        if (ctx != null && ctx.mounted) widget.open(ctx);
      });
    });
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: Builder(builder: (_) => widget.child));
}
