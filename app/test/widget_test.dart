import 'package:flutter_test/flutter_test.dart';
import 'package:paysafe_saathi/main.dart';

void main() {
  testWidgets('starts at language picker', (tester) async {
    await tester.pumpWidget(const PaySafeSaathiApp());

    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
  });
}
