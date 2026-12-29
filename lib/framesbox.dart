import 'package:flutter/material.dart';

import 'main.dart' show gold;
import 'userframe.dart';

/// صندوق الإطارات التجريبية: the art frames Mohamed sent, shown over an
/// avatar so their transparent centre reads correctly.
class FramesBoxScreen extends StatelessWidget {
  const FramesBoxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060504),
      appBar: AppBar(title: const Text('صندوق الإطارات التجريبية')),
      body: ValueListenableBuilder<String>(
        valueListenable: myFrame,
        builder: (context, selected, _) => GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(14),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: .86,
        children: [
          for (final f in kFrames)
            GestureDetector(
              onTap: () async {
                await saveMyFrame(f.id == selected ? '' : f.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(f.id == selected ? 'اتشال الإطار' : 'الإطار اتفعّل: ${f.label}'),
                  ));
                }
              },
              child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF14100B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: gold.withOpacity(.5)),
              ),
              padding: const EdgeInsets.all(8),
              child: Column(children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Stack(alignment: Alignment.center, children: [
                        FractionallySizedBox(
                          widthFactor: .52,
                          heightFactor: .52,
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [Color(0xFF3A2A12), Color(0xFF0B0805)]),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.person, color: Color(0xFFE8B84A), size: 34),
                          ),
                        ),
                        if (f.asset.isNotEmpty) Image.asset(f.asset, fit: BoxFit.contain),
                        if (f.id == selected)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(color: Color(0xFF0E9F5A), shape: BoxShape.circle),
                              child: const Icon(Icons.check, size: 14, color: Colors.white),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(f.label,
                    style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFFFFE9A8), fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
