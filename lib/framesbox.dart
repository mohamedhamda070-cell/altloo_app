import 'package:flutter/material.dart';

import 'main.dart' show gold;

/// صندوق الإطارات التجريبية: the art frames Mohamed sent, shown over an
/// avatar so their transparent centre reads correctly.
class FramesBoxScreen extends StatelessWidget {
  const FramesBoxScreen({super.key});

  static const _frames = <List<String>>[
    ['assets/frames/vip1.png', 'VIP 1'],
    ['assets/frames/vip5.png', 'VIP 5'],
    ['assets/frames/vip6.png', 'VIP 6'],
    ['assets/frames/vip8.png', 'VIP 8'],
    ['assets/frames/star.png', 'إطار النخبة'],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060504),
      appBar: AppBar(title: const Text('صندوق الإطارات التجريبية')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(14),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: .86,
        children: [
          for (final f in _frames)
            Container(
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
                        Image.asset(f[0], fit: BoxFit.contain),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(f[1],
                    style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFFFFE9A8), fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
            ),
        ],
      ),
    );
  }
}
