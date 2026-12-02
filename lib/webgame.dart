import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart' show gold;

/// Simple in-app browser for web games. Falls back to the phone browser when
/// an in-app web view is not available.
class WebGamePage extends StatefulWidget {
  final String title;
  final String url;
  const WebGamePage({super.key, required this.title, required this.url});

  @override
  State<WebGamePage> createState() => _WebGamePageState();
}

class _WebGamePageState extends State<WebGamePage> {
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      await launchUrl(Uri.parse(widget.url), mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      try {
        await launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);
      } catch (_) {
        if (mounted) setState(() => failed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title), backgroundColor: const Color(0xFF1B1109), foregroundColor: gold),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.sports_esports, color: gold, size: 64),
              const SizedBox(height: 14),
              Text(widget.title, style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('اللعبة بتفتح في المتصفح. ارجع للتطبيق بعد ما تخلص.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.6)),
              if (failed) ...[
                const SizedBox(height: 10),
                const Text('مقدرناش نفتح اللعبة.', style: TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _open,
                style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                child: const Text('افتح اللعبة'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
