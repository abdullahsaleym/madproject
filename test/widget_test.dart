import 'package:findback/screens/onboarding_screen.dart';
import 'package:findback/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Onboarding shows the first page', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const OnboardingScreen()));
    expect(find.text('Report in seconds'), findsOneWidget);
  });
}
