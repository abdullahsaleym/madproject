import 'package:findback/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Splash shows app name and moves to onboarding', (tester) async {
    await tester.pumpWidget(const FindBackApp());
    expect(find.text('FindBack', findRichText: true), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Report in seconds'), findsOneWidget);
  });
}
