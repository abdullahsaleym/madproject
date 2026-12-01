import 'package:flutter/material.dart';

import '../main.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Page {
  final IconData icon;
  final List<IconData> orbit;
  final LinearGradient gradient;
  final String title;
  final String body;
  const _Page(this.icon, this.orbit, this.gradient, this.title, this.body);
}

const _pages = [
  _Page(
    Icons.add_a_photo_rounded,
    [Icons.place_rounded, Icons.schedule_rounded, Icons.description_rounded],
    AppGradients.ocean,
    'Report in seconds',
    'Snap up to 3 photos, add where and when – that’s it. Works for both lost and found items.',
  ),
  _Page(
    Icons.auto_awesome_rounded,
    [Icons.palette_rounded, Icons.sell_rounded, Icons.category_rounded],
    AppGradients.ai,
    'AI finds the match',
    'Our AI reads every photo and ranks likely matches for you. No more scrolling through hundreds of posts.',
  ),
  _Page(
    Icons.verified_user_rounded,
    [Icons.lock_rounded, Icons.chat_bubble_rounded, Icons.handshake_rounded],
    AppGradients.found,
    'Verified hand-back',
    'Owners answer a verification question before contact details are shared, keeping claims honest.',
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _pages.length - 1) {
      Navigator.pushReplacementNamed(context, Routes.login);
    } else {
      _controller.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_index];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [page.gradient.colors.first.withValues(alpha: 0.16), AppColors.bg],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Text('${_index + 1} / ${_pages.length}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: AppColors.textSecondary)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pushReplacementNamed(context, Routes.login),
                      child: const Text('Skip'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _PageBody(page: _pages[i]),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: i == _index ? _pages[i].gradient : null,
                        color: i == _index ? null : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: GradientButton(
                  gradient: page.gradient,
                  onPressed: _next,
                  icon: _index == _pages.length - 1
                      ? Icons.rocket_launch_rounded
                      : Icons.arrow_forward_rounded,
                  label: _index == _pages.length - 1 ? 'Get Started' : 'Next',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  final _Page page;
  const _PageBody({required this.page});

  @override
  Widget build(BuildContext context) {
    final c = page.gradient.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Column(
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: c.first.withValues(alpha: 0.10)),
                ),
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: c.last.withValues(alpha: 0.12)),
                ),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: page.gradient,
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: AppShadows.glow(c.first),
                  ),
                  child: Icon(page.icon, size: 60, color: Colors.white),
                ),
                Positioned(top: 18, left: 30, child: _orbit(page.orbit[0], c.first)),
                Positioned(top: 50, right: 14, child: _orbit(page.orbit[1], c.last)),
                Positioned(bottom: 22, left: 56, child: _orbit(page.orbit[2], c.last)),
                const Positioned(
                  bottom: 46,
                  right: 40,
                  child: Icon(Icons.auto_awesome, color: Color(0xFFFFC53D), size: 26),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Text(page.title,
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 14),
          Text(page.body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15.5, color: AppColors.textSecondary, height: 1.55)),
        ],
      ),
    );
  }

  Widget _orbit(IconData icon, Color c) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.soft(c),
        ),
        child: Icon(icon, color: c, size: 22),
      );
}
