import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/screens/home_screen.dart';

void main() {
  testWidgets('checking a supplied scam sample shows a warning result', (
    tester,
  ) async {
    const sample =
        '[TEST-SPAM] Urgent: Aapka [BRAND] KYC expire ho gaya hai. Account '
        'block hone se bachane ke liye abhi update karein: [FAKE-LINK]';
    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen(language: 'Hinglish')),
    );

    await tester.enterText(find.byType(TextField), sample);
    await tester.tap(find.text('Check this message'));
    await tester.pumpAndSettle();

    expect(find.text('AMBER · Be careful'), findsOneWidget);
    expect(
      find.text(
        'A financial, account, delivery, or reward claim asks you to take an action.',
      ),
      findsOneWidget,
    );
  });
}
