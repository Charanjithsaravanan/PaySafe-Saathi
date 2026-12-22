import 'package:flutter_test/flutter_test.dart';

import '../lib/risk/risk_assessor.dart';
import '../lib/rules/rules_engine.dart';

void main() {
  group('RiskAssessor', () {
    final assessor = RiskAssessor();

    test('returns green for a message with no triggered rules', () {
      final result = assessor.assess('Your parcel is out for delivery.');

      expect(result.verdict, RiskVerdict.green, reason: '${result.rules}');
      expect(result.score, 0);
      expect(result.rules, isEmpty);
    });

    test('returns amber for a single high-weight warning', () {
      final result = assessor.assess(
        'Approve this UPI collect request to receive your money.',
        language: 'Hindi',
      );

      expect(result.verdict, RiskVerdict.amber);
      expect(result.reason, contains('चेतावनी'));
      expect(result.rules, hasLength(1), reason: '${result.rules}');
    });

    test('returns red when multiple warning signals combine', () {
      final result = assessor.assess(
        'Urgent! Approve this UPI collect request to receive your refund '
        'at https://bit.ly/refund',
        language: 'Tamil',
      );

      expect(result.verdict, RiskVerdict.red);
      expect(result.reason, contains('மோசடி'));
      expect(result.score, greaterThanOrEqualTo(60));
    });

    test('flags the unusual parcel reply message as amber, not green', () {
      final result = assessor.assess(
        'ALERT: Your parcel from Chennai Express (#CH-9042) is currently doing '
        'yoga on the roof of your building. Reply NAMASTE to confirm delivery '
        'or BHOOK to reschedule.',
      );

      expect(result.verdict, RiskVerdict.amber);
      expect(
        result.rules.map((rule) => rule.id),
        contains(RuleId.suspiciousDeliveryReply),
      );
    });

    test('uses English reason for an unsupported language', () {
      final result = assessor.assess('Ordinary message', language: 'Unknown');

      expect(result.reason, 'No common scam warning signs were detected.');
    });
  });
}
