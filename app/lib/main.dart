import 'dart:async';

import 'package:flutter/material.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'screens/home_screen.dart';
import 'screens/language_picker_screen.dart';

void main() {
  runApp(const PaySafeSaathiApp());
}

class PaySafeSaathiApp extends StatelessWidget {
  const PaySafeSaathiApp({super.key});

  Widget _languagePicker() => LanguagePickerScreen(
        buildHome: (language) => SaathiHome(language: language),
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PaySafe Saathi',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B57)),
          useMaterial3: true,
        ),
        home: _languagePicker(),
        routes: {
          '/language': (_) => _languagePicker(),
        },
      );
}

class SaathiHome extends StatefulWidget {
  const SaathiHome({super.key, required this.language});

  final String language;

  @override
  State<SaathiHome> createState() => _SaathiHomeState();
}

class _SaathiHomeState extends State<SaathiHome> {
  StreamSubscription<List<SharedMediaFile>>? _sharedMediaSubscription;

  @override
  void initState() {
    super.initState();
    _sharedMediaSubscription =
        ReceiveSharingIntent.instance.getMediaStream().listen(_openSharedMedia);
    ReceiveSharingIntent.instance.getInitialMedia().then((media) {
      _openSharedMedia(media);
      ReceiveSharingIntent.instance.reset();
    });
  }

  void _openSharedMedia(List<SharedMediaFile> media) {
    String? content;
    for (final item in media) {
      if (item.type != SharedMediaType.text &&
          item.type != SharedMediaType.url) {
        continue;
      }
      final itemContent = item.message?.trim().isNotEmpty == true
          ? item.message!.trim()
          : item.path.trim();
      if (itemContent.isNotEmpty) {
        content = itemContent;
        break;
      }
    }
    if (!mounted || content == null) return;
    _openSharedText(content);
  }

  void _openSharedText(String? text) {
    if (!mounted || text == null || text.trim().isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HomeScreen(language: widget.language, initialText: text),
      ),
    );
  }

  @override
  void dispose() {
    _sharedMediaSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HomeScreen(language: widget.language);
}
