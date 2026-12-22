import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/risk/risk_assessor.dart';

void main() {
  const examplesByFile = <String, String>{
    'hindi.csv': 'Hindi',
    'hinglish.csv': 'Hinglish',
    'tamil.csv': 'Tamil',
    'tanglish.csv': 'Tanglish',
    'telugu.csv': 'Telugu',
    'tenglish.csv': 'Tenglish',
  };
  for (final entry in examplesByFile.entries) {
    test('all curated ${entry.value} scam examples warn', () {
      final lines = File('../data/curated/${entry.key}')
          .readAsLinesSync()
          .skip(1);
      final examples = <String>[];
      final rowPattern = RegExp(
        '^(?:"((?:""|[^"])*)"|(.+)),${entry.value},scam,[a-z_]+\$',
      );

      for (final line in lines) {
        final match = rowPattern.firstMatch(line);
        expect(match, isNotNull, reason: 'Invalid CSV row: $line');
        final quotedText = match!.group(1);
        examples.add(
          (quotedText ?? match.group(2)!).replaceAll('""', '"'),
        );
      }

      expect(examples, hasLength(50));
      final assessor = RiskAssessor();
      final greenCases = <int>[];
      for (var index = 0; index < examples.length; index++) {
        if (assessor.assess(examples[index], language: entry.value).verdict ==
            RiskVerdict.green) {
          greenCases.add(index + 1);
        }
      }
      expect(greenCases, isEmpty, reason: 'Still GREEN: $greenCases');
    });
  }

  test('synthetic safe test messages remain green in every language', () {
    final lines = File('../data/test.csv').readAsLinesSync().skip(1);
    final safeRowPattern = RegExp(
      r'^(?:"((?:""|[^"])*)"|(.+)),([^,]+),safe,[a-z_]+$',
    );
    final assessor = RiskAssessor();
    var safeCount = 0;

    for (final line in lines) {
      if (!RegExp(r',safe,[a-z_]+$').hasMatch(line)) continue;
      final match = safeRowPattern.firstMatch(line);
      expect(match, isNotNull, reason: 'Invalid safe test row: $line');
      final quotedText = match!.group(1);
      final text = (quotedText ?? match.group(2)!).replaceAll('""', '"');
      final language = match.group(3)!;
      expect(
        assessor.assess(text, language: language).verdict,
        RiskVerdict.green,
        reason: 'Unexpected warning for $language safe message: $text',
      );
      safeCount++;
    }

    expect(safeCount, greaterThan(0));
  });
}
