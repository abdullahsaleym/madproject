import 'package:flutter/material.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      // Signed-in users skip onboarding and go straight home.
      Navigator.pushReplacementNamed(
          context, AuthService.instance.signedIn ? Routes.home : Routes.onboarding);
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoIn = CurvedAnimation(
        parent: _anim, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
    final textIn = CurvedAnimation(
        parent: _anim, curve: const Interval(0.35, 0.9, curve: Curves.easeOut));
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppGradients.brand),
        child: Stack(
          children: [
            Positioned(top: -80, right: -60, child: _circle(260, 0.10)),
            Positioned(bottom: -100, left: -80, child: _circle(300, 0.08)),
            Positioned(top: 160, left: 30, child: _circle(40, 0.15)),
            Positioned(bottom: 200, right: 40, child: _circle(24, 0.2)),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: logoIn,
                    child: const AppLogo(size: 116, inverted: true),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: textIn,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.3), end: Offset.zero)
                          .animate(textIn),
                      child: const Column(
                        children: [
                          Text.rich(
                            TextSpan(children: [
                              TextSpan(text: 'Find'),
                              TextSpan(
                                  text: 'Back',
                                  style: TextStyle(color: Color(0xFFFFE27A))),
                            ]),
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.2),
                          ),
                          SizedBox(height: 6),
                          Text('Lost it? We’ll help you get it back.',
                              style: TextStyle(color: Colors.white70, fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: Center(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double d, double a) => Container(
        width: d,
        height: d,
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)),
      );
}
