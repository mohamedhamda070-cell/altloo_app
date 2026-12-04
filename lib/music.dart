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
  String url = '';
  bool paused = false;
  AudioPlayer get player => _ap;
  final ValueNotifier<int> tick = ValueNotifier(0);

  Future<void> handle(Map e, {required bool live, required VoidCallback onChange}) async {
    void ch() {
      tick.value++;
      onChange();
    }

    final p = Map.from(e['payload'] ?? {});
    final on = p['on'] == true;
    if (!on) {
      playing = false;
      paused = false;
      url = '';
      title = '';
      try {
        await _ap.stop();
      } catch (_) {}
      ch();
      return;
    }
    final wantPaused = p['paused'] == true;
    if (wantPaused) {
      if (!live) return;
      paused = true;
      try {
        await _ap.pause();
      } catch (_) {}
      ch();
      return;
    }
    if (live && paused && url == '${p['url']}') {
      paused = false;
      try {
        await _ap.resume();
      } catch (_) {}
      ch();
      return;
    }
    paused = false;
    Duration offset = Duration.zero;
    if (!live) {
      final at = DateTime.tryParse('${e['at']}');
      if (at == null) return;
      final d = DateTime.now().toUtc().difference(at.toUtc());
      if (d.inMinutes > 6) return; // stale, track is probably over
      offset = d;
    }
    try {
      url = '${p['url']}';
      title = '${p['title'] ?? 'موسيقى'}';
      if (title.length > 14) title = '${title.substring(0, 14)}…';
      playing = true;
      ch();
      await _ap.setReleaseMode(ReleaseMode.loop);
      await _ap.setVolume(localMuted ? 0 : 0.8);
      await _ap.play(UrlSource('${p['url']}'));
      if (offset.inSeconds > 2) await _ap.seek(offset);
    } catch (_) {
      playing = false;
      ch();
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

void hostMusicSheet(BuildContext context, String roomId, bool playing, {bool host = true, RoomMusic? music}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => _MusicList(roomId: roomId, playing: playing, host: host, outer: context, music: music),
  );
}

class _MusicList extends StatefulWidget {
  final String roomId;
  final bool playing, host;
  final BuildContext outer;
  final RoomMusic? music;
  const _MusicList({required this.roomId, required this.playing, required this.host, required this.outer, this.music});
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

  Future<void> _send(String url, String title, bool on, {bool paused = false}) async {
    if (demo) {
      if (mounted) setState(() {});
      return;
    }
    try {
      await Supabase.instance.client.rpc('room_music', params: {'p_room': widget.roomId, 'p_url': url, 'p_title': title, 'p_on': on, 'p_paused': paused});
    } catch (_) {
      _msg('مقدرناش ننفذ الأمر');
    }
  }

  int get _cur => songs.indexWhere((x) => '${x['url']}' == (widget.music?.url ?? '#'));

  Future<void> _step(int d) async {
    if (songs.isEmpty) return;
    final c = _cur;
    final i = c < 0 ? 0 : (c + d + songs.length) % songs.length;
    await _send('${songs[i]['url']}', '${songs[i]['title']}', true);
  }

  Future<void> _togglePause() async {
    final m = widget.music;
    if (m == null || !m.playing) return;
    if (m.paused) {
      await _send(m.url, m.title, true);
    } else {
      await _send(m.url, m.title, true, paused: true);
    }
  }

  Future<void> _play(Map s) async {
    if (demo) return;
    await _send('${s['url']}', '${s['title']}', true);
  }

  Future<void> _add() async {
    Navigator.pop(context);
    await _pickAndAdd(widget.outer, widget.roomId);
  }

  Future<void> _stop() async {
    await _send('', '', false);
  }

  Widget _ctl(IconData i, VoidCallback f, {bool big = false}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: big ? 62 : 44,
          height: big ? 62 : 44,
          decoration: BoxDecoration(shape: BoxShape.circle, color: big ? gold : const Color(0xFF3A2C1C), border: Border.all(color: gold, width: 1.5)),
          child: Icon(i, color: big ? Colors.black : gold, size: big ? 34 : 24),
        ),
      );

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _player() {
    final m = widget.music;
    final playing = m?.playing == true || (demo && widget.playing);
    if (!playing) return const SizedBox.shrink();
    final paused = m?.paused == true;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: const Color(0xFF2A241E), borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.5))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(paused ? 'متوقفة مؤقتًا: ${m?.title ?? ''}' : 'شغّالة دلوقتي: ${m?.title ?? 'أغنية الصباح'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        if (m != null)
          StreamBuilder<Duration>(
            stream: m.player.onPositionChanged,
            builder: (_, sp) => StreamBuilder<Duration>(
              stream: m.player.onDurationChanged,
              builder: (_, sd) {
                final pos = sp.data ?? Duration.zero, dur = sd.data ?? Duration.zero;
                final v = dur.inMilliseconds > 0 ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0) : 0.0;
                return Row(children: [
                  Text(_fmt(pos), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: LinearProgressIndicator(value: v, minHeight: 4, color: gold, backgroundColor: Colors.white12))),
                  Text(_fmt(dur), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ]);
              },
            ),
          ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _ctl(Icons.stop, _stop),
          _ctl(Icons.skip_next, () => _step(1)),
          _ctl(paused ? Icons.play_arrow : Icons.pause, _togglePause, big: true),
          _ctl(Icons.skip_previous, () => _step(-1)),
        ]),
        const SizedBox(height: 4),
        const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Text('إيقاف', style: TextStyle(color: Colors.white54, fontSize: 11)),
          Text('التالي', style: TextStyle(color: Colors.white54, fontSize: 11)),
          Text('إيقاف مؤقت / تشغيل', style: TextStyle(color: Colors.white54, fontSize: 11)),
          Text('السابق', style: TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
      ]),
    );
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
              widget.music == null ? _player() : ValueListenableBuilder<int>(valueListenable: widget.music!.tick, builder: (_, __, ___) => _player()),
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
                          leading: Icon('${s['url']}' == (widget.music?.url ?? '#') ? Icons.equalizer : Icons.play_circle_fill, color: gold),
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
