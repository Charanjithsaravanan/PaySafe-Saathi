import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../risk/risk_assessor.dart';
import 'mock_payment_screen.dart';
import 'qr_scan_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.language, this.initialText});

  final String language;
  final String? initialText;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _messageController = TextEditingController();
  final _riskAssessor = RiskAssessor();

  @override
  void initState() {
    super.initState();
    _messageController.text = widget.initialText ?? '';
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialText != null && widget.initialText != oldWidget.initialText) {
      _messageController.text = widget.initialText!;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _checkMessage([String? text]) async {
    final message = (text ?? _messageController.text).trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste a message or scan a QR code first.')),
      );
      return;
    }
    _messageController.text = message;
    final assessment = _riskAssessor.assess(message, language: widget.language);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          language: widget.language,
          message: message,
          assessment: assessment,
        ),
      ),
    );
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || data?.text == null) return;
    _messageController.text = data!.text!;
  }

  Future<void> _scanQr() async {
    final payload = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const QrScanScreen()),
    );
    if (payload != null && mounted) await _checkMessage(payload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('PaySafe Saathi'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacementNamed('/language'),
              child: Text(widget.language),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Check before you pay',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('Check a message or payment QR before sending money.'),
              const SizedBox(height: 20),
              TextField(
                controller: _messageController,
                minLines: 5,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Paste message or UPI payment text',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pasteFromClipboard,
                icon: const Icon(Icons.content_paste),
                label: const Text('Paste from clipboard'),
              ),
              FilledButton.icon(
                onPressed: () => _checkMessage(),
                icon: const Icon(Icons.shield),
                label: const Text('Check this message'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _scanQr,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan payment QR'),
              ),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.payment),
                  title: const Text('Try a simulated UPI payment'),
                  subtitle: const Text('See the safety warning before the mock PIN step.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MockPaymentScreen(language: widget.language),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Share a message to PaySafe Saathi from another app to check it here.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}
