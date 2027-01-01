import 'package:flutter/material.dart';

/// Mohamed's three ranking frames, used exactly as he drew them: the avatar
/// sits in the transparent circle and the name in the plate under it, with the
/// wings, crown and bottom gem left untouched.
class RankFrame extends StatelessWidget {
  final int rank; // 1, 2, 3
  final String? avatarUrl;
  final String name;
  final double width;
  final String? value;

  const RankFrame({super.key, required this.rank, required this.name, this.avatarUrl, this.width = 118, this.value});

  // Measured from the artwork: hole centre 50% / 40.6%, hole radius 26% of the
  // frame width, name plate centred at 66.5% of the height.
  static const double _aspect = 1.89;
  static const double _holeCx = .5;
  static const double _holeCy = .406;
  static const double _holeR = .26;
  static const double _plateCy = .665;

  String get _asset => switch (rank) {
        1 => 'assets/rankframes/rank1.png',
        2 => 'assets/rankframes/rank2.png',
        _ => 'assets/rankframes/rank3.png',
      };

  Color get _plateInk => switch (rank) {
        1 => const Color(0xFF3A2606),
        2 => const Color(0xFF22262E),
        _ => const Color(0xFF3A1410),
      };

  @override
  Widget build(BuildContext context) {
    final w = width;
    final h = w * _aspect;
    final d = w * _holeR * 2;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: w,
        height: h,
        child: Stack(children: [
          Positioned(
            left: w * _holeCx - d / 2,
            top: h * _holeCy - d / 2,
            child: Container(
              width: d,
              height: d,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF120C06)),
              child: ClipOval(
                child: _pic(d),
              ),
            ),
          ),
          Positioned.fill(child: IgnorePointer(child: Image.asset(_asset, fit: BoxFit.contain))),
          Positioned(
            left: w * .26,
            right: w * .26,
            top: h * _plateCy - h * .040,
            height: h * .080,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: w * .085,
                    fontWeight: FontWeight.w900,
                    color: _plateInk,
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
      if (value != null)
        Padding(
          padding: EdgeInsets.only(top: w * .02),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _coin(15),
            const SizedBox(width: 3),
            Text(value!,
                style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFFFFE9A8), fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ),
    ]);
  }

  /// The app's own coin: the gold star coin from the wallet and the gift
  /// prices, never a currency symbol.
  Widget _coin(double d) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF3B0), Color(0xFFFFD24A), Color(0xFFB07A12)],
          ),
          border: Border.all(color: const Color(0xFFFFF0B0), width: 0.8),
          boxShadow: [BoxShadow(color: const Color(0xFFE8B84A).withOpacity(.7), blurRadius: 6)],
        ),
        child: Icon(Icons.star, size: d * .66, color: const Color(0xFF6B4300)),
      );

  Widget _pic(double d) {
    final u = avatarUrl ?? '';
    if (u.isEmpty) return _fallback(d);
    if (u.startsWith('assets/')) return Image.asset(u, fit: BoxFit.cover);
    return Image.network(u, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback(d));
  }

  Widget _fallback(double d) => Container(
        width: d,
        height: d,
        color: const Color(0xFF241708),
        child: Icon(Icons.person, color: const Color(0xFFE8B84A), size: d * .55),
      );
}

// build trigger: publish the games + rank frames APK
