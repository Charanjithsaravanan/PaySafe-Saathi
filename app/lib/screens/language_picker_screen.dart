import 'package:flutter/material.dart';

class LanguagePickerScreen extends StatelessWidget {
  const LanguagePickerScreen({super.key, required this.buildHome});

  final Widget Function(String language) buildHome;

  static const languages = [
    ('English', 'English'),
    ('Hindi', 'हिन्दी'),
    ('Telugu', 'తెలుగు'),
    ('Tamil', 'தமிழ்'),
    ('Hinglish', 'Hindi in English letters'),
    ('Tanglish', 'Tamil in English letters'),
    ('Tenglish', 'Telugu in English letters'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Image.asset(
                'assets/brand/paysafe_saathi_logo.png',
                width: 36,
                height: 36,
              ),
              const SizedBox(width: 8),
              const Text('PaySafe Saathi'),
            ],
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Image.asset(
                  'assets/brand/paysafe_saathi_logo.png',
                  width: 176,
                  height: 176,
                  semanticLabel: 'PaySafe Saathi app logo',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Choose your language',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('You can change this later. Your messages stay on this device.'),
              const SizedBox(height: 20),
              for (final (language, displayName) in languages)
                Card(
                  child: ListTile(
                    title: Text(displayName),
                    subtitle: language == displayName ? null : Text(language),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                    onTap: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => buildHome(language),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}
