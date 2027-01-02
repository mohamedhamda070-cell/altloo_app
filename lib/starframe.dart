import 'package:flutter/material.dart';

import 'goldtheme.dart';

/// The frame only one account wears: the animated gold winged frame he sent
/// as a green-screen video. The plate carries his own name, so it is his and
/// nobody else's — it is never offered in the frame picker.
const int kStarFramePublicId = 10002;

bool wearsStarFrame(int? publicId) => publicId == kStarFramePublicId;

/// Asset geometry: the picture is 360x220, its transparent centre (where the
/// face goes) is a circle of radius 41.6 at (180, 104).
const double _kHoleFrac = 0.2311; // hole diameter / picture width
const double _kHoleDy = 0.0273;   // hole centre sits this far above the middle

/// Avatar with the animated star frame drawn around it. The box is the size
/// of the frame, so callers that need to keep a tight layout should wrap it in
/// an OverflowBox or a fixed-height SizedBox.
class StarFrameAvatar extends StatelessWidget {
  final String? url;
  final double size; // diameter of the avatar, the frame follows from it
  final IconData? fallbackIcon;
  const StarFrameAvatar({super.key, this.url, this.size = 52, this.fallbackIcon});

  @override
  Widget build(BuildContext context) {
    final w = size / _kHoleFrac;
    final h = w * 220 / 360;
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: G.black,
              border: Border.all(color: G.bronzeDark, width: 1.5),
            ),
            child: ClipOval(
              child: (url != null && url!.isNotEmpty)
                  ? Image.network(url!, width: size, height: size, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fallback(size))
                  : _fallback(size),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Transform.translate(
                offset: Offset(0, _kHoleDy * h),
                child: Image.asset('assets/frames/star_anim.webp', fit: BoxFit.contain),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallback(double s) => Container(
        width: s,
        height: s,
        color: const Color(0xFF1E1E1E),
        child: Icon(fallbackIcon ?? Icons.person, color: G.gold, size: s * .55),
      );
}
