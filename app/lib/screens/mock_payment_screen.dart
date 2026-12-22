import 'package:flutter/material.dart';

import '../risk/risk_assessor.dart';

class MockPaymentScreen extends StatefulWidget {
  const MockPaymentScreen({super.key, required this.language});

  final String language;

  @override
  State<MockPaymentScreen> createState() => _MockPaymentScreenState();
}

class _MockPaymentScreenState extends State<MockPaymentScreen> {
  final _payeeController = TextEditingController(text: 'unknown-user@okaxls');
  final _amountController = TextEditingController(text: '500');
  final _assessor = RiskAssessor();
  RiskAssessment? _assessment;
  bool _showPinDemo = false;

  @override
  void dispose() {
    _payeeController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _checkBeforePin() {
    final payee = _payeeController.text.trim();
    final amount = _amountController.text.trim();
    if (payee.isEmpty || amount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a payee and amount.')),
      );
      return;
    }
    final assessment = _assessor.assess(
      'Pay Rs $amount to $payee',
      language: widget.language,
    );
    setState(() {
      _assessment = assessment;
      _showPinDemo = false;
    });
  }

  Color _colorFor(RiskVerdict verdict) => switch (verdict) {
        RiskVerdict.green => Colors.green.shade800,
        RiskVerdict.amber => Colors.orange.shade800,
        RiskVerdict.red => Colors.red.shade800,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Simulated UPI payment')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(Icons.account_balance, size: 48),
              const SizedBox(height: 8),
              const Text(
                'Mock payment only',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Text(
                'No money will be sent. This demo never asks for a real UPI PIN.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _payeeController,
                decoration: const InputDecoration(
                  labelText: 'Payee UPI ID',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount (Rs)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _checkBeforePin,
                child: const Text('Check before PIN step'),
              ),
              if (_assessment case final assessment?) ...[
                const SizedBox(height: 20),
                Card(
                  color: _colorFor(assessment.verdict).withOpacity(0.10),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          switch (assessment.verdict) {
                            RiskVerdict.green => 'GREEN · Looks safer',
                            RiskVerdict.amber => 'AMBER · Be careful',
                            RiskVerdict.red => 'RED · Payment stopped',
                          },
                          style: TextStyle(
                            color: _colorFor(assessment.verdict),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(assessment.reason),
                        for (final rule in assessment.rules)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.warning_amber),
                            title: Text(rule.reason),
                            trailing: Text('+${rule.weight}'),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (assessment.verdict == RiskVerdict.red)
                  const OutlinedButton(
                    onPressed: null,
                    child: Text('PIN step blocked by safety warning'),
                  )
                else if (_showPinDemo)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Mock PIN step only\n'
                        'This is a demo. Do not enter or share a real PIN.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  OutlinedButton(
                    onPressed: () => setState(() => _showPinDemo = true),
                    child: const Text('Continue to mock PIN step'),
                  ),
              ],
            ],
          ),
        ),
      );
}
