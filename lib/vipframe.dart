import 'package:flutter/material.dart';

import 'main.dart' show gold;

/// Avatar circle with an optional VIP frame (levels 1 to 8) drawn over it.
class VipAvatar extends StatelessWidget {
  final String name;
  final String? url;
  final int level;
  final double size;
  final bool speaking;
  const VipAvatar({super.key, required this.name, this.url, this.level = 0, this.size = 70, this.speaking = false});

  @override
  Widget build(BuildContext context) {
    final lv = level.clamp(0, 8);
    final d = lv > 0 ? size * 0.56 : size * 0.8;
    final cy = lv > 0 ? size * 0.46 : size * 0.5;
    final avatar = Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gold,
        border: Border.all(color: speaking ? Colors.greenAccent : Colors.transparent, width: speaking ? 3 : 0),
        image: url != null && url!.isNotEmpty ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover) : null,
      ),
      alignment: Alignment.center,
      child: url != null && url!.isNotEmpty
          ? null
          : Text(name.isEmpty ? '?' : name.characters.first, style: TextStyle(color: Colors.black, fontSize: d * 0.45, fontWeight: FontWeight.bold)),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: (size - d) / 2, top: cy - d / 2, child: avatar),
        if (lv > 0) Positioned.fill(child: IgnorePointer(child: Image.asset('assets/vip/vip$lv.png', fit: BoxFit.contain))),
      ]),
    );
  }
}
