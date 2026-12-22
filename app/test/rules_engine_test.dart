import 'package:flutter_test/flutter_test.dart';

import '../lib/rules/rules_engine.dart';

void main() {
  group('RulesEngine', () {
    final engine = RulesEngine();

    test('flags a collect request that asks the user to approve payment', () {
      final rules = engine.evaluate(
        'Approve this UPI collect request to receive your money.',
      );

      expect(rules.map((rule) => rule.id), contains(RuleId.collectRequest));
      expect(
        rules.singleWhere((rule) => rule.id == RuleId.collectRequest).weight,
        RulesEngine.collectRequestWeight,
      );
    });

    test('does not flag an informational collect-request mention alone', () {
      final rules = engine.evaluate('A UPI collect request was received.');

      expect(
        rules.map((rule) => rule.id),
        isNot(contains(RuleId.collectRequest)),
      );
    });

    test('flags a lookalike brand in a VPA and in a URL', () {
      expect(
        engine.evaluate('Send to user@okaxls').map((rule) => rule.id),
        contains(RuleId.lookalikeBrand),
      );
      expect(
        engine
            .evaluate('Verify at https://paytmm-secure.example')
            .map((rule) => rule.id),
        contains(RuleId.lookalikeBrand),
      );
    });

    test('does not flag an exact known brand in a VPA', () {
      expect(
        engine.evaluate('Pay user@okaxis').map((rule) => rule.id),
        isNot(contains(RuleId.lookalikeBrand)),
      );
    });

    test(
      'flags malformed UPI payloads and accepts a valid payment payload',
      () {
        expect(
          engine.evaluate('upi://pay?pa=not-a-vpa').map((rule) => rule.id),
          contains(RuleId.malformedUpiPayload),
        );
        expect(
          engine
              .evaluate('upi://pay?pa=merchant%40okaxis&am=25.50&cu=INR')
              .map((rule) => rule.id),
          isNot(contains(RuleId.malformedUpiPayload)),
        );
      },
    );

    test('flags urgency and shortened links', () {
      final rules = engine.evaluate(
        'Urgent! Verify your account today at https://bit.ly/account-check',
      );

      expect(rules.map((rule) => rule.id), contains(RuleId.urgency));
      expect(rules.map((rule) => rule.id), contains(RuleId.shortenedLink));
    });

    test('flags delivery messages using unusual reply words', () {
      const message =
          'ALERT: Your parcel from Chennai Express (#CH-9042) is '
          'currently doing yoga on the roof of your building. Reply NAMASTE '
          'to confirm delivery or BHOOK to reschedule.';
      final rules = engine.evaluate(message);

      expect(
        rules.map((rule) => rule.id),
        contains(RuleId.suspiciousDeliveryReply),
      );
    });

    test('does not flag ordinary delivery updates or standard reply words', () {
      expect(
        engine
            .evaluate(
              'Your parcel is out for delivery today. Track it in the official app.',
            )
            .map((rule) => rule.id),
        isNot(contains(RuleId.suspiciousDeliveryReply)),
      );
      expect(
        engine
            .evaluate(
              'Your delivery is pending. Reply YES to confirm or NO to reschedule.',
            )
            .map((rule) => rule.id),
        isNot(contains(RuleId.suspiciousDeliveryReply)),
      );
    });

    test('returns each triggered rule once with its configured weight', () {
      final rules = engine.evaluate(
        'Urgent: approve the UPI collect request to receive your refund at https://bit.ly/refund',
      );

      expect(rules.map((rule) => rule.id).toSet(), {
        RuleId.collectRequest,
        RuleId.urgency,
        RuleId.shortenedLink,
      }, reason: '$rules');
      expect(rules.every((rule) => rule.weight > 0), isTrue);
    });
  });
}
