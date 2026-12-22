import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../risk/risk_assessor.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.language,
    required this.message,
    required this.assessment,
  });

  final String language;
  final String message;
  final RiskAssessment assessment;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final FlutterTts _tts = FlutterTts();

  static const _speechLocales = {
    'English': 'en-IN',
    'Hindi': 'hi-IN',
    'Telugu': 'te-IN',
    'Tamil': 'ta-IN',
    'Hinglish': 'hi-IN',
    'Tanglish': 'ta-IN',
    'Tenglish': 'te-IN',
  };

  Color get _verdictColor => switch (widget.assessment.verdict) {
        RiskVerdict.green => Colors.green.shade800,
        RiskVerdict.amber => Colors.orange.shade800,
        RiskVerdict.red => Colors.red.shade800,
      };

  String get _verdictLabel => switch (widget.assessment.verdict) {
        RiskVerdict.green => 'GREEN · Looks safer',
        RiskVerdict.amber => 'AMBER · Be careful',
        RiskVerdict.red => 'RED · Likely scam',
      };

  Future<void> _speakReason() async {
    await _tts.setLanguage(_speechLocales[widget.language] ?? 'en-IN');
    await _tts.speak(widget.assessment.reason);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Safety check')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                color: _verdictColor.withOpacity(0.10),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _verdictLabel,
                        style: TextStyle(
                          color: _verdictColor,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(widget.assessment.reason),
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          tooltip: 'Listen to reason',
                          onPressed: _speakReason,
                          icon: const Icon(Icons.volume_up),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Risk score: ${widget.assessment.score}'),
              const SizedBox(height: 12),
              const Text('Triggered checks', style: TextStyle(fontWeight: FontWeight.bold)),
              if (widget.assessment.rules.isEmpty)
                const ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('No rules were triggered'),
                  contentPadding: EdgeInsets.zero,
                ),
              for (final rule in widget.assessment.rules)
                ListTile(
                  leading: const Icon(Icons.warning_amber),
                  title: Text(rule.reason),
                  trailing: Text('+${rule.weight}'),
                  contentPadding: EdgeInsets.zero,
                ),
              const SizedBox(height: 8),
              const Text(
                'This check is a safety aid, not a guarantee. Never share your UPI PIN.',
              ),
              const SizedBox(height: 16),
              SelectableText(
                widget.message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
}
