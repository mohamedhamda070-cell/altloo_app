import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The VIP frames Mohamed sent, as a pickable list. The id is what gets saved;
/// the asset is what gets drawn around an avatar.
class FrameItem {
  final String id;
  final String asset;
  final String label;
  const FrameItem(this.id, this.asset, this.label);
}

const List<FrameItem> kFrames = [
  FrameItem('none', '', 'بدون إطار'),
  FrameItem('vip1', 'assets/frames/vip1.png', 'VIP 1'),
  FrameItem('vip5', 'assets/frames/vip5.png', 'VIP 5'),
  FrameItem('vip6', 'assets/frames/vip6.png', 'VIP 6'),
  FrameItem('vip8', 'assets/frames/vip8.png', 'VIP 8'),
  FrameItem('star', 'assets/frames/star.png', 'إطار النخبة'),
];

String frameAsset(String id) {
  for (final f in kFrames) {
    if (f.id == id) return f.asset;
  }
  return '';
}

/// The frame the signed-in user picked. Kept on the device so the choice holds
/// across restarts, and watched by every avatar so a new pick shows at once.
final ValueNotifier<String> myFrame = ValueNotifier<String>('');

Future<void> loadMyFrame() async {
  try {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('my_frame');
    myFrame.value = saved ?? '';
  } catch (_) {}
}

Future<void> saveMyFrame(String id) async {
  myFrame.value = id;
  try {
    final p = await SharedPreferences.getInstance();
    if (id.isEmpty) {
      await p.remove('my_frame');
    } else {
      await p.setString('my_frame', id);
    }
  } catch (_) {}
}
