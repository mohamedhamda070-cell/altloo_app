import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'banners.dart';
import 'dlog.dart';
import 'gifts.dart';
import 'main.dart' show demo, demoGifts, gold, livekitUrl, buildTag;

String fmtCoins(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class SeatInfo {
  final String id, name;
  final bool speaking, muted, isMe;
  SeatInfo(this.id, this.name,
      {this.speaking = false, this.muted = false, this.isMe = false});
}

class RoomScreen extends StatefulWidget {
  final String roomId, name;
  final int seats;
  const RoomScreen(
      {super.key, required this.roomId, required this.name, required this.seats});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  lk.Room? _room;
  String _status = 'بيتوصل... ()';
  bool _micOn = false;
  List<SeatInfo> _seats = [];
  int _listeners = 0;
  int _coins = 0;
  bool _owner = false;

  @override
  void initState() {
    super.initState();
    demo ? _loadDemo() : _connect();
    if (demo && demoGifts) WidgetsBinding.instance.addPostFrameCallback((_) => _gifts());
  }

  void _loadDemo() {
    setState(() {
      _coins = 1000000;
      _status = '';
      _micOn = true;
      _listeners = 14;
      _seats = [
        SeatInfo('10002', 'محمد', speaking: true, isMe: true),
        SeatInfo('10015', 'أحمد', speaking: true),
        SeatInfo('10021', 'سارة', muted: true),
        SeatInfo('10034', 'كريم'),
      ];
    });
  }

  Future<void> _connect() async {
    try {
      await dlog('room: start $buildTag');
      try {
        await Permission.bluetoothConnect.request();
        await Permission.microphone.request();
      } catch (_) {}
      final res = await Supabase.instance.client.functions.invoke(
        'livekit-token',
        body: {'room_id': widget.roomId, 'can_speak': true},
      );
      await dlog('room: token ok');
      await dlog('room: data type ${res.data.runtimeType}');
      final data = res.data as Map;
      await dlog('room: creating Room');
      final room = lk.Room();
      await dlog('room: Room created');
      room.addListener(_refresh);
      final l = room.createListener();
      await dlog('room: listener ok');
      l.on<lk.RoomDisconnectedEvent>((e) => dlog('room: disconnected ${e.reason}'));
      try {
        final c = Supabase.instance.client;
        final w = await c.from('wallets').select().eq('user_id', c.auth.currentUser!.id).single();
        _coins = (w['balance'] as num).toInt();
        final p = await c.from('profiles').select('role').eq('id', c.auth.currentUser!.id).single();
        _owner = p['role'] == 'owner';
      } catch (_) {}
      await dlog('room: connecting');
      await room.connect(livekitUrl, data['token'] as String).timeout(const Duration(seconds: 25));
      await dlog('room: connected');
      _room = room;
      _refresh();
      if (mounted) setState(() => _status = '');
    } catch (e) {
      final t = e.toString();
      await dlog('room: connect error $t');
      if (mounted) setState(() => _status = 'مقدرناش نوصل. جرب تاني.\n${t.length > 140 ? t.substring(0, 140) : t}');
    }
  }

  void _refresh() {
    final room = _room;
    if (room == null || !mounted) return;
    final all = <lk.Participant>[
      if (room.localParticipant != null) room.localParticipant!,
      ...room.remoteParticipants.values,
    ];
    final onMic = all.where((p) => p.isMicrophoneEnabled()).toList();
    setState(() {
      _micOn = room.localParticipant?.isMicrophoneEnabled() ?? false;
      _seats = [
        for (final p in onMic.take(widget.seats))
          SeatInfo(p.identity, p.name.isEmpty ? p.identity : p.name,
              speaking: p.isSpeaking, isMe: p is lk.LocalParticipant)
      ];
      _listeners = all.length - _seats.length;
    });
  }

  Future<void> _toggleMic() async {
    if (demo) {
      setState(() => _micOn = !_micOn);
      return;
    }
    final room = _room;
    if (room == null) {
      _msg('لسه بيتوصل. استنى ثانية.');
      return;
    }
    try {
      if (!_micOn) {
        if (_seats.length >= widget.seats) {
          _msg('المقاعد كلها مليانة');
          return;
        }
        await dlog('mic: asking permission');
        final st = await Permission.microphone.request();
        await dlog('mic: permission $st');
        if (!st.isGranted) {
          _msg('لازم تسمح للمايك من إعدادات الموبايل');
          if (st.isPermanentlyDenied) await openAppSettings();
          return;
        }
      }
      await dlog('mic: enabling=${!_micOn}');
      await room.localParticipant?.setMicrophoneEnabled(!_micOn);
      await dlog('mic: done');
      _refresh();
    } catch (e) {
      await dlog('mic: error $e');
      _msg('المايك فيه مشكلة: ${e.toString().length > 100 ? e.toString().substring(0, 100) : e}');
    }
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  void _gifts() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (_) => GiftSheet(
        roomId: widget.roomId,
        coins: _coins,
        targets: demo
            ? [
                for (final s in _seats)
                  if (!s.isMe) GiftTarget(s.id, s.name)
              ]
            : [
                for (final p in _room?.remoteParticipants.values ?? <lk.RemoteParticipant>[])
                  GiftTarget(p.identity, p.name.isEmpty ? p.identity : p.name),
                if (_owner && _room?.localParticipant != null)
                  GiftTarget(_room!.localParticipant!.identity, 'أنا (تجربة)'),
              ],
      ),
    );
  }

  @override
  void dispose() {
    _room?.removeListener(_refresh);
    _room?.disconnect();
    _room?.dispose();
    super.dispose();
  }

  Widget _chip(IconData i, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.6))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 15, color: gold), const SizedBox(width: 4), Text(t, style: const TextStyle(fontSize: 12, color: gold))]),
      );

  Widget _roundBtn(IconData i, String label, VoidCallback f, {bool on = false}) => Column(children: [
        InkWell(
          onTap: f,
          customBorder: const CircleBorder(),
          child: Container(
            width: 58, height: 58,
            decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : Colors.black45, border: Border.all(color: gold, width: 1.5)),
            child: Icon(i, color: on ? Colors.black : gold, size: 28),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ]);

  @override
  Widget build(BuildContext context) {
    final slots = widget.seats;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF0D1B3A), Color(0xFF3B2A5A), Color(0xFFB5603A), Color(0xFF2A150A)], stops: [0, .45, .75, 1]),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                _chip(Icons.headphones, '$_listeners'),
                const SizedBox(width: 6),
                _chip(Icons.monetization_on, fmtCoins(_coins)),
                const Spacer(),
                Text(widget.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: gold)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward, color: gold)),
              ]),
            ),
            if (_status.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
                child: Text(_status, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ),
            const Padding(padding: EdgeInsets.fromLTRB(14, 8, 14, 0), child: BannerCarousel(height: 56)),
            Expanded(
              child: GridView.count(
                crossAxisCount: 4,
                padding: const EdgeInsets.all(14),
                mainAxisSpacing: 14,
                crossAxisSpacing: 6,
                childAspectRatio: 0.78,
                children: [
                  for (var i = 0; i < slots; i++) i < _seats.length ? _seat(_seats[i]) : _empty(i + 1),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _roundBtn(Icons.logout, 'خروج', () => Navigator.pop(context)),
                _roundBtn(Icons.card_giftcard, 'الهدايا', _gifts),
                _roundBtn(_micOn ? Icons.mic : Icons.mic_off, _micOn ? 'اقفل المايك' : 'افتح المايك', _toggleMic, on: _micOn),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _seat(SeatInfo s) => Column(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: s.speaking ? gold : gold.withOpacity(.35),
                  width: s.speaking ? 3 : 1)),
          child: CircleAvatar(
              radius: 28,
              backgroundColor: gold,
              child: Text(s.name.isEmpty ? '?' : s.name.characters.first,
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.bold))),
        ),
        const SizedBox(height: 6),
        Text(s.isMe ? '${s.name} (أنت)' : s.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12)),
        if (s.muted) const Icon(Icons.mic_off, size: 14, color: Colors.white54),
      ]);

  Widget _empty(int n) => Column(children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black26,
              border: Border.all(color: gold.withOpacity(.35))),
          child: Icon(Icons.chair_alt, color: gold.withOpacity(.35)),
        ),
        const SizedBox(height: 6),
        Text('$n', style: const TextStyle(fontSize: 12, color: Colors.white38)),
      ]);
}
