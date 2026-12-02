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

void hostMusicSheet(BuildContext context, String roomId, bool playing, {bool host = true}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => _MusicList(roomId: roomId, playing: playing, host: host, outer: context),
  );
}

class _MusicList extends StatefulWidget {
  final String roomId;
  final bool playing, host;
  final BuildContext outer;
  const _MusicList({required this.roomId, required this.playing, required this.host, required this.outer});
  @override
  State<_MusicList> createState() => _MusicListState();
}

class _MusicListState extends State<_MusicList> {
  List<Map> songs = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        songs = Uri.base.queryParameters['mempty'] == '1'
            ? []
            : [
                {'id': '1', 'title': 'أغنية الصباح', 'url': ''},
                {'id': '2', 'title': 'ليالي القاهرة', 'url': ''},
                {'id': '3', 'title': 'سهرة الغرفة', 'url': ''},
              ];
      });
      return;
    }
    try {
      final r = await Supabase.instance.client.from('room_playlist').select('id,title,url').eq('room_id', widget.roomId).order('created_at');
      if (mounted) setState(() { songs = [for (final x in r) Map.from(x)]; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(widget.outer).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _play(Map s) async {
    Navigator.pop(context);
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('room_music', params: {'p_room': widget.roomId, 'p_url': s['url'], 'p_title': s['title'], 'p_on': true});
    } catch (_) {
      _msg('مقدرناش نشغّل الأغنية');
    }
  }

  Future<void> _add() async {
    Navigator.pop(context);
    await _pickAndAdd(widget.outer, widget.roomId);
  }

  Future<void> _stop() async {
    Navigator.pop(context);
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('room_music', params: {'p_room': widget.roomId, 'p_url': '', 'p_title': '', 'p_on': false});
    } catch (_) {}
  }

  Widget _emptyState() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.card_giftcard, size: 92, color: gold.withOpacity(.85)),
          const SizedBox(height: 12),
          const Text('هذه القائمة لا تحتوي على أغانٍ', style: TextStyle(color: Colors.white70, fontSize: 15)),
          const SizedBox(height: 18),
          if (widget.host)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(colors: [Color(0xFFFFD36B), Color(0xFFE0A32A)]),
                  boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: _add,
                  child: const Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('إضافة موسيقى', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 17)),
                      SizedBox(width: 8),
                      Icon(Icons.music_note, color: Colors.black, size: 22),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1C1814),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .72),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 46, height: 4, margin: const EdgeInsets.only(top: 10), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                child: Row(children: [
                  IconButton(icon: const Icon(Icons.add, color: gold, size: 28), onPressed: widget.host ? _add : null),
                  Expanded(
                    child: Text('الموسيقى (${songs.length})',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                  IconButton(icon: const Icon(Icons.search, color: gold), onPressed: () {}),
                ]),
              ),
              if (widget.playing)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.stop_circle, color: Colors.redAccent),
                  title: const Text('وقف الموسيقى', style: TextStyle(color: Colors.white)),
                  onTap: _stop,
                ),
              if (loading)
                const Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator())
              else if (songs.isEmpty)
                _emptyState()
              else
                Flexible(
                  child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(12, 4, 12, 18), children: [
                    for (final s in songs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A241E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: gold.withOpacity(.25)),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.play_circle_fill, color: gold),
                          title: Text('${s['title']}', style: const TextStyle(color: Colors.white)),
                          onTap: () => _play(s),
                          trailing: widget.host
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  onPressed: () async {
                                    if (!demo) {
                                      try {
                                        await Supabase.instance.client.rpc('delete_room_song', params: {'p_id': s['id']});
                                      } catch (_) {}
                                    }
                                    setState(() => songs.remove(s));
                                  },
                                )
                              : null,
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> _pickAndAdd(BuildContext context, String roomId) async {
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
    await c.rpc('add_room_song', params: {'p_room': roomId, 'p_title': title, 'p_url': url});
    msg('الأغنية اتضافت للقايمة 🎵');
  } catch (e) {
    msg('مقدرناش نشغّل الأغنية');
  }
}
