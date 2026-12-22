import '../rules/rules_engine.dart';

enum RiskVerdict { green, amber, red }

class RiskAssessment {
  const RiskAssessment({
    required this.verdict,
    required this.score,
    required this.reason,
    required this.rules,
  });

  final RiskVerdict verdict;
  final int score;
  final String reason;
  final List<TriggeredRule> rules;
}

class RiskAssessor {
  RiskAssessor({RulesEngine? rulesEngine})
      : _rulesEngine = rulesEngine ?? RulesEngine();

  final RulesEngine _rulesEngine;

  RiskAssessment assess(String message, {String language = 'English'}) {
    final rules = _rulesEngine.evaluate(message);
    final score = rules.fold<int>(0, (total, rule) => total + rule.weight);
    final verdict = score >= 60
        ? RiskVerdict.red
        : score >= 30
            ? RiskVerdict.amber
            : RiskVerdict.green;

    return RiskAssessment(
      verdict: verdict,
      score: score,
      reason: _reason(verdict, language),
      rules: List.unmodifiable(rules),
    );
  }

  String _reason(RiskVerdict verdict, String language) {
    const reasons = <String, Map<RiskVerdict, String>>{
      'English': {
        RiskVerdict.green: 'No common scam warning signs were detected.',
        RiskVerdict.amber: 'Some warning signs found. Verify before paying.',
        RiskVerdict.red: 'Strong scam warning signs. Do not pay or share your PIN.',
      },
      'Hindi': {
        RiskVerdict.green: 'धोखाधड़ी के सामान्य संकेत नहीं मिले।',
        RiskVerdict.amber: 'कुछ चेतावनी संकेत मिले। भुगतान से पहले जाँचें।',
        RiskVerdict.red: 'धोखाधड़ी के प्रबल संकेत हैं। पैसे न भेजें और PIN साझा न करें।',
      },
      'Telugu': {
        RiskVerdict.green: 'సాధారణ మోస సూచనలు కనిపించలేదు.',
        RiskVerdict.amber: 'కొన్ని హెచ్చరిక సూచనలు ఉన్నాయి. చెల్లించే ముందు తనిఖీ చేయండి.',
        RiskVerdict.red: 'మోసానికి బలమైన సూచనలు ఉన్నాయి. డబ్బు పంపకండి, PIN పంచుకోకండి.',
      },
      'Tamil': {
        RiskVerdict.green: 'பொதுவான மோசடி எச்சரிக்கை அறிகுறிகள் இல்லை.',
        RiskVerdict.amber: 'சில எச்சரிக்கை அறிகுறிகள் உள்ளன. பணம் செலுத்தும் முன் சரிபார்க்கவும்.',
        RiskVerdict.red: 'மோசடிக்கான வலுவான அறிகுறிகள் உள்ளன. பணம் அனுப்பவோ PIN பகிரவோ வேண்டாம்.',
      },
      'Hinglish': {
        RiskVerdict.green: 'Scam ke common warning signs nahi mile.',
        RiskVerdict.amber: 'Kuch warning signs mile. Pay karne se pehle verify karo.',
        RiskVerdict.red: 'Scam ke strong signs hain. Pay mat karo, PIN share mat karo.',
      },
      'Tanglish': {
        RiskVerdict.green: 'Common scam warning signs edhuvum kidaikkala.',
        RiskVerdict.amber: 'Sila warning signs irukku. Pay panna munnaadi verify pannunga.',
        RiskVerdict.red: 'Scam signs strong-aa irukku. Pay pannadheenga, PIN share pannadheenga.',
      },
      'Tenglish': {
        RiskVerdict.green: 'Common scam warning signs kanipinchaledu.',
        RiskVerdict.amber: 'Konni warning signs unnayi. Pay chese mundu verify cheyyandi.',
        RiskVerdict.red: 'Scam signs strong-ga unnayi. Pay cheyyakandi, PIN share cheyyakandi.',
      },
    };
    return reasons[language]?[verdict] ?? reasons['English']![verdict]!;
  }
}
