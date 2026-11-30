import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

/// Plays the room's current track locally. The host uploads one file and
/// every phone in the room plays the same link.
class RoomMusic {
  final AudioPlayer _ap = AudioPlayer();
  bool playing = false;
  bool localMuted = false;
  String title = '';

  Future<void> handle(Map e, {required bool live, required VoidCallback onChange}) async {
    final p = Map.from(e['payload'] ?? {});
    final on = p['on'] == true;
    if (!on) {
      playing = false;
      title = '';
      try {
        await _ap.stop();
      } catch (_) {}
      onChange();
      return;
    }
    Duration offset = Duration.zero;
    if (!live) {
      final at = DateTime.tryParse('${e['at']}');
      if (at == null) return;
      final d = DateTime.now().toUtc().difference(at.toUtc());
      if (d.inMinutes > 6) return; // stale, track is probably over
      offset = d;
    }
    try {
      title = '${p['title'] ?? 'موسيقى'}';
      if (title.length > 14) title = '${title.substring(0, 14)}…';
      playing = true;
      onChange();
      await _ap.setReleaseMode(ReleaseMode.loop);
      await _ap.setVolume(localMuted ? 0 : 0.8);
      await _ap.play(UrlSource('${p['url']}'));
      if (offset.inSeconds > 2) await _ap.seek(offset);
    } catch (_) {
      playing = false;
      onChange();
    }
  }

  void toggleLocalMute() {
    localMuted = !localMuted;
    _ap.setVolume(localMuted ? 0 : 0.8);
  }

  void dispose() {
    _ap.dispose();
  }
}

void hostMusicSheet(BuildContext context, String roomId, bool playing) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1B1109),
    useRootNavigator: true,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('🎵 موسيقى الغرفة', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.upload_file, color: gold),
            title: const Text('اختار أغنية من الموبايل (mp3، لحد 15 ميجا)'),
            onTap: () async {
              Navigator.pop(ctx);
              await _pickAndPlay(context, roomId);
            },
          ),
          if (playing)
            ListTile(
              leading: const Icon(Icons.stop_circle, color: Colors.redAccent),
              title: const Text('وقف الموسيقى'),
              onTap: () async {
                Navigator.pop(ctx);
                if (demo) return;
                try {
                  await Supabase.instance.client.rpc('room_music', params: {'p_room': roomId, 'p_url': '', 'p_title': '', 'p_on': false});
                } catch (_) {}
              },
            ),
        ]),
      ),
    ),
  );
}

Future<void> _pickAndPlay(BuildContext context, String roomId) async {
  void msg(String t) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  try {
    final r = await FilePicker.platform.pickFiles(type: FileType.audio, withData: true);
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes;
    if (bytes == null) {
      msg('مقدرناش نقرأ الملف');
      return;
    }
    if (bytes.length > 15 * 1024 * 1024) {
      msg('الملف كبير (أكتر من 15 ميجا)');
      return;
    }
    msg('بنرفع الأغنية...');
    final c = Supabase.instance.client;
    final ext = (f.extension ?? 'mp3').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final path = '${c.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await c.storage.from('music').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: ext == 'm4a' ? 'audio/mp4' : 'audio/mpeg'));
    final url = c.storage.from('music').getPublicUrl(path);
    final title = f.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    await c.rpc('room_music', params: {'p_room': roomId, 'p_url': url, 'p_title': title, 'p_on': true});
    msg('الأغنية اشتغلت في الغرفة 🎵');
  } catch (e) {
    msg('مقدرناش نشغّل الأغنية');
  }
}
