import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'gifts.dart';
import 'main.dart' show demo, demoGifts;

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
  String _status = 'بيتوصل...';
  bool _micOn = false;
  List<SeatInfo> _seats = [];
  int _listeners = 0;
  int _coins = 0;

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
      final res = await Supabase.instance.client.functions.invoke(
        'livekit-token',
        body: {'room_id': widget.roomId, 'can_speak': true},
      );
      final data = res.data as Map;
      final room = lk.Room();
      room.addListener(_refresh);
      final w = await Supabase.instance.client.from('wallets').select().eq('user_id', Supabase.instance.client.auth.currentUser!.id).single();
      _coins = (w['balance'] as num).toInt();
      await room.connect(data['url'] as String, data['token'] as String);
      _room = room;
      _refresh();
      setState(() => _status = '');
    } catch (e) {
      if (mounted) setState(() => _status = 'مقدرناش نوصل. جرب تاني.');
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
    if (room == null) return;
    if (!_micOn) {
      if (_seats.length >= widget.seats) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('المقاعد كلها مليانة')));
        return;
      }
      final st = await Permission.microphone.request();
      if (!st.isGranted) return;
    }
    await room.localParticipant?.setMicrophoneEnabled(!_micOn);
    _refresh();
  }

  void _gifts() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      builder: (_) => GiftSheet(
        roomId: widget.roomId,
        coins: _coins,
        targets: [
          for (final s in _seats)
            if (!s.isMe) GiftTarget(s.id, s.name)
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

  @override
  Widget build(BuildContext context) {
    final slots = widget.seats;
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      body: Column(children: [
        if (_status.isNotEmpty)
          Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_status, style: const TextStyle(color: Colors.white70))),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text('المستمعين: $_listeners',
              style: const TextStyle(color: Colors.white70)),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 18,
            crossAxisSpacing: 8,
            childAspectRatio: 0.78,
            children: [
              for (var i = 0; i < slots; i++)
                i < _seats.length ? _seat(_seats[i]) : _empty(i + 1),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Row(children: [
            IconButton.outlined(
                onPressed: _gifts,
                iconSize: 28,
                padding: const EdgeInsets.all(12),
                icon: const Icon(Icons.card_giftcard)),
            const SizedBox(width: 12),
            Expanded(child: FilledButton.icon(
            onPressed: _toggleMic,
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30))),
            icon: Icon(_micOn ? Icons.mic : Icons.mic_off),
            label: Text(_micOn ? 'اقفل المايك' : 'افتح المايك',
                style: const TextStyle(fontSize: 18)),
          )),
          ]),
        ),
      ]),
    );
  }

  Widget _seat(SeatInfo s) => Column(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: s.speaking ? Colors.white : Colors.white24,
                  width: s.speaking ? 3 : 1)),
          child: CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white,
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
              border: Border.all(color: Colors.white24)),
          child: const Icon(Icons.chair_alt, color: Colors.white24),
        ),
        const SizedBox(height: 6),
        Text('$n', style: const TextStyle(fontSize: 12, color: Colors.white38)),
      ]);
}
