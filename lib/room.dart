import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'goldtheme.dart';
import 'customgift.dart';
import 'imagegift.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'banners.dart';
import 'rocket.dart';
import 'dlog.dart';
import 'dm.dart';
import 'social.dart';
import 'roomicons_a.dart';
import 'tabicons.dart';
import 'roomicons_b.dart';
import 'store.dart';
import 'music.dart';
import 'minimize.dart';
import 'marquee.dart' show hidePrizes;
import 'gifts.dart';
import 'badges.dart';
import 'luckyfx.dart';
import 'main.dart' show demo, demoGifts, gold, livekitUrl, buildTag;
import 'starframe.dart';
import 'vipframe.dart';
import 'roomsettings.dart';
import 'ranking.dart';
import 'games.dart';
import 'roomskin.dart';
import 'gamesheet.dart';
import 'userframe.dart';

String fmtCoins(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class SeatInfo {
  final String id, name;
  final bool speaking, muted, isMe;
  SeatInfo(this.id, this.name, {this.speaking = false, this.muted = false, this.isMe = false});
}

class RoomScreen extends StatefulWidget {
  final String roomId, name;
  final int seats;
  const RoomScreen({super.key, required this.roomId, required this.name, required this.seats});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  lk.Room? _room;
  String _status = 'بيتوصل...';
  bool _micOn = false; // sitting on a mic seat
  bool _muted = false;
  final RoomMusic _music = RoomMusic();
  final List<Map> _emojis = [];
  bool _speakerOn = true;
  bool _fxOff = false;
  bool _roomLocked = false;
  bool _lockedOut = false;
  bool _roomOwner = false;
  String? _roomCover;
  bool _canCover = false;
  bool _appOwner = false;
  Set<String> _ghosts = {};
  int _theme = 0;
  static const _themes = [
    [Color(0xFF0D1B3A), Color(0xFF3B2A5A), Color(0xFFB5603A), Color(0xFF2A150A)],
    [Color(0xFF0B2A1F), Color(0xFF14664A), Color(0xFFB8963A), Color(0xFF1A1208)],
    [Color(0xFF2A0B3A), Color(0xFF6A2BB5), Color(0xFFD06AA8), Color(0xFF1A0A20)],
    [Color(0xFF3A0B14), Color(0xFF8A1F2B), Color(0xFFE08A3D), Color(0xFF1F0A0A)],
    [Color(0xFF0A1A2A), Color(0xFF1F5A8A), Color(0xFF5ADBD0), Color(0xFF0A1218)],
    [Color(0xFF111111), Color(0xFF3A3A3A), Color(0xFF8A7A4A), Color(0xFF0A0A0A)],
  ];
  List<SeatInfo> _seats = [];
  List<SeatInfo?> _slotInfo = [];
  Set<int> _lockedSet = {};
  final Map<int, Map> _dbSeats = {};
  bool _dbLoaded = false;
  int _ownerPid = 0;
  int _listeners = 0;
  int _coins = 0;
  bool _host = false;
  bool _canMusic = false;
  Timer? _presence;
  bool _admin = false;
  String _myId = '';
  final _chat = TextEditingController();
  final _chatNode = FocusNode();
  List<String> _here = [];
  bool _following = false;
  String? _panel;
  double _vol = 1;
  List<Map> _dms = [];
  bool _dmsLoading = false;
  bool _followBusy = false;

  // live events
  final List<Map> _events = [];
  final Set<int> _seen = {};
  int _lastId = 0;
  Timer? _poll;
  RealtimeChannel? _ch;
  final Map<String, Map> _prof = {}; // public_id -> profile row
  final Map<String, int> _charm = {}; // public_id -> gift coins received
  final List<Map> _flyers = [];
  final List<int> _luckyBadges = [];
  final List<Map> _entries = [];
  final List<Map> _custom = [];
  Map? _banner;
  Map? _marquee;
  // --- luck gift flight, combo and win (see luckyfx.dart) ---
  Map? _launch; // the gift flying up from the bottom
  Map? _burst; // the copy landing on every occupied mic seat
  int _combo = 0;
  int _win = 0;
  int _multReached = 0;
  bool _congrats = false;
  String _lastLuckGift = '';
  String _lastLuckEmoji = '';
  String? _lastLuckImage;
  List<BannerItem> _stripBanners = [];
  bool _roomBannerOn = false;
  bool _rocketOn = false;
  int _stripIdx = 0;
  int _rkLevel = 1, _rkTotal = 0, _rkTarget = 500000;
  bool _rkLaunched = false, _rkPlayed = false, _rocketFx = false;
  Timer? _rkTimer, _stripTimer;
  final Map<int, bool> _seatMuted = {};
  int _fxKey = 0;

  @override
  void initState() {
    super.initState();
    loadGiftImages();
    _stripTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _stripBanners.length < 2) return;
      setState(() => _stripIdx = (_stripIdx + 1) % _stripBanners.length);
    });
    _rkTimer = Timer.periodic(const Duration(seconds: 15), (_) => _loadRocket());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStrip());
    final pn = Uri.base.queryParameters['panel'];
    if (pn != null && pn.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _togglePanel(pn); });
    Badges.load().then((_) { if (mounted) setState(() {}); });
    if (demo) {
      _loadDemo();
      if (demoGifts || Uri.base.queryParameters['gifts'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => _gifts());
      final inv = Uri.base.queryParameters['inv'];
      if (inv == 'slot') { _micOn = true; WidgetsBinding.instance.addPostFrameCallback((_) => _slotTap(11)); }
      if (inv == 'sheet') WidgetsBinding.instance.addPostFrameCallback((_) => _inviteSheet(2));
      if (Uri.base.queryParameters['gift'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => _gifts());
      if (inv == 'prompt') WidgetsBinding.instance.addPostFrameCallback((_) => _inviteReceived({'name': 'سهرة الشلة', 'payload': {'idx': 2}}));
      if (inv == 'tools') WidgetsBinding.instance.addPostFrameCallback((_) => _toolsSheet());
      if (inv == 'music') WidgetsBinding.instance.addPostFrameCallback((_) => hostMusicSheet(context, widget.roomId, Uri.base.queryParameters['music'] == '1', music: _music));
      if (const bool.fromEnvironment('DEMO_PIN')) WidgetsBinding.instance.addPostFrameCallback((_) => _askPin('الغرفة دي مقفولة. اكتب الباسورد'));
    } else {
      _connect();
    }
  }

  void _loadDemo() {
    _coins = 1000000;
    if (_ownerPid == 0) _ownerPid = 6200925;
    _status = '';
    _micOn = true;
    _listeners = 14;
    _canCover = true;
    _myId = '10002';
    _host = true;
    _seats = [
      SeatInfo('10002', 'محمد', speaking: true, isMe: true),
      SeatInfo('10015', 'أحمد', speaking: true),
      SeatInfo('10021', 'سارة', muted: true),
      SeatInfo('10034', 'كريم'),
      SeatInfo('10040', 'نور'),
      SeatInfo('10041', 'هدى'),
      SeatInfo('10042', 'يوسف'),
      SeatInfo('10043', 'ليلى'),
    ];
    for (var i = 0; i < _seats.length; i++) {
      _prof[_seats[i].id] = {'vip_level': i, 'display_name': _seats[i].name};
    }
    _slotInfo = [for (var i = 0; i < widget.seats; i++) i < _seats.length ? _seats[i] : null];
    _here = [for (final s in _seats) s.id, '10050', '10051', '10052', '10053'];
    if (widget.seats > 9) _lockedSet = {9};
    _charm['10015'] = 532;
    _charm['10021'] = 1200;
    _events.addAll([
      {'id': 1, 'kind': 'join', 'name': 'سارة', 'payload': {'vip': 3}},
      {'id': 2, 'kind': 'chat', 'name': 'أحمد', 'text': 'السلام عليكم يا شباب'},
      {'id': 3, 'kind': 'chat', 'name': 'كريم', 'text': 'منورين الروم 🌹'},
      {'id': 4, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_name': 'تاج النخبة', 'icon': 'crown', 'qty': 1, 'to_name': 'سارة', 'total': 20000, 'payout': 0, 'mult': 0, 'to_id': 10021}},
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Uri.base.queryParameters['fx'] == 'lucky') {
        _fx({'id': 98, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_id': 'ig_cola', 'gift_name': 'كولا V7', 'icon': 'img', 'qty': 1, 'to_name': 'أحمد', 'total': 50, 'payout': 250000, 'bonus': 10, 'mult': 250, 'to_id': 10015}});
        return;
      }
      _fx({'id': 99, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_name': 'تاج النخبة', 'icon': 'crown', 'qty': 3, 'to_name': 'سارة', 'total': 60000, 'payout': 0, 'mult': 0, 'to_id': 10021}});
    });
  }

  Future<void> _connect() async {
    final c = Supabase.instance.client;
    try {
      await dlog('room: start $buildTag');
      try {
        await Permission.bluetoothConnect.request();
        await Permission.microphone.request();
      } catch (_) {}
      final res = await c.functions.invoke('livekit-token', body: {'room_id': widget.roomId, 'can_speak': true});
      await dlog('room: token ok');
      final data = res.data as Map;
      try {
        try {
          final w = await c.from('wallets').select().eq('user_id', c.auth.currentUser!.id).single();
          _coins = (w['balance'] as num).toInt();
        } catch (e) {
          dlog('wallet read: $e');
        }
        final p = await c.from('profiles').select('role,public_id').eq('id', c.auth.currentUser!.id).single();
        _admin = p['role'] == 'owner' || p['role'] == 'admin';
        _appOwner = p['role'] == 'owner';
        _myId = '${p['public_id']}';
        final r = await c.from('rooms').select('owner_id,locked,theme,cover_url').eq('id', widget.roomId).single();
        _host = _admin || r['owner_id'] == c.auth.currentUser!.id;
        try {
          _canMusic = _host || (await c.rpc('i_can_manage_music', params: {'p_room': widget.roomId})) == true;
        } catch (_) {
          _canMusic = _host;
        }
        _roomLocked = r['locked'] == true;
        _theme = ((r['theme'] ?? 0) as num).toInt().clamp(0, 5);
        _roomOwner = r['owner_id'] == c.auth.currentUser!.id;
        _roomCover = r['cover_url'] as String?;
        _canCover = _host;
        if (_roomLocked && !_roomOwner && !_appOwner) _lockedOut = true;
        try {
          final g = await c.rpc('get_ghosts') as List;
          _ghosts = {for (final x in g) '${x['public_id']}'};
        } catch (_) {}
        try {
          final op = await c.from('profiles').select('public_id').eq('id', r['owner_id']).single();
          _ownerPid = (op['public_id'] as num).toInt();
          _loadFollow();
        } catch (_) {}
      } catch (e) {
        dlog('identity load: $e');
      }
      if (_lockedOut) {
        if (mounted) setState(() => _status = 'الغرفة مقفولة');
        await Future.delayed(const Duration(milliseconds: 300));
        var ok = false;
        for (var t = 0; t < 3 && mounted && !ok; t++) {
          final pin = await _askPin(t == 0 ? 'الغرفة دي مقفولة. اكتب الباسورد' : 'الباسورد غلط، جرب تاني');
          if (pin == null) break;
          try {
            ok = (await c.rpc('check_room_pin', params: {'p_room': widget.roomId, 'p_pin': pin})) == true;
          } catch (_) {
            if (mounted) setState(() => _status = 'محاولات كتير. جرب بعد شوية.');
            return;
          }
        }
        if (!ok) {
          if (mounted) {
            setState(() => _status = 'مقدرناش ندخل الغرفة المقفولة');
            Navigator.pop(context);
          }
          return;
        }
        if (mounted) setState(() => _status = 'بيتوصل...');
      }
      await dlog('room: creating Room');
      final room = lk.Room();
      await dlog('room: Room created');
      room.addListener(_refresh);
      final l = room.createListener();
      l.on<lk.RoomDisconnectedEvent>((e) => dlog('room: disconnected ${e.reason}'));
      l.on<lk.RoomReconnectingEvent>((e) => dlog('room: reconnecting'));
      l.on<lk.RoomReconnectedEvent>((e) => dlog('room: reconnected'));
      l.on<lk.LocalTrackPublishedEvent>((e) => dlog('room: my track published ${e.publication.kind}'));
      l.on<lk.TrackSubscribedEvent>((e) => dlog('room: subscribed to ${e.participant.identity} ${e.track.kind}'));
      l.on<lk.ParticipantConnectedEvent>((e) => dlog('room: joined ${e.participant.identity}'));
      await dlog('room: connecting');
      await room.connect(livekitUrl, data['token'] as String).timeout(const Duration(seconds: 25));
      await dlog('room: connected');
      _room = room;
      try {
        await lk.Hardware.instance.setSpeakerphoneOn(true);
      } catch (e) {
        await dlog('speaker: $e');
      }
      await _loadSeats();
      _refresh();
      if (mounted) setState(() => _status = '');
      _startEvents();
      if (!_appOwner) {
        try {
          await c.rpc('post_join', params: {'p_room': widget.roomId});
        } catch (_) {}
        try {
          await c.rpc('notify_room_enter', params: {'p_room': widget.roomId});
        } catch (_) {}
      }
    } catch (e) {
      final t = e.toString();
      await dlog('room: connect error $t');
      final kicked = t.contains('kicked');
      if (mounted) {
        setState(() => _status = kicked
            ? 'اتطردت من الغرفة دي. جرب بعد شوية.'
            : 'مقدرناش نوصل. جرب تاني.\n${t.length > 140 ? t.substring(0, 140) : t}');
      }
    }
  }

  // ---- live events: realtime + a 3s poll as safety net
  void _ping() {
    if (demo) return;
    Supabase.instance.client.rpc('room_ping', params: {'p_room': widget.roomId}).then((_) {}, onError: (_) {});
  }

  Future<void> _startEvents() async {
    final c = Supabase.instance.client;
    _ping();
    _presence?.cancel();
    _presence = Timer.periodic(const Duration(seconds: 30), (_) => _ping());
    try {
      final old = await c.from('room_events').select().eq('room_id', widget.roomId).order('id', ascending: false).limit(40);
      for (final e in old.reversed) {
        _ingest(Map.from(e), animate: false);
        final ep = e['payload'];
        if (e['kind'] == 'tool' && ep is Map && '${ep['k']}' == 'clear_chat' && mounted) {
          setState(() => _events.removeWhere((x) => x['kind'] == 'chat'));
        }
      }
      for (final e in old) {
        if (e['kind'] == 'music') {
          _music.handle(Map.from(e), live: false, onChange: () { if (mounted) setState(() {}); });
          break;
        }
      }
    } catch (e) {
      dlog('events load: $e');
    }
    try {
      _ch = c
          .channel('room-${widget.roomId}')
          .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'room_events',
              filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
              callback: (p) => _ingest(Map.from(p.newRecord)))
          .subscribe();
    } catch (e) {
      dlog('realtime: $e');
    }
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final rows = await c.from('room_events').select().eq('room_id', widget.roomId).gt('id', _lastId).order('id').limit(50);
        for (final e in rows) {
          _ingest(Map.from(e));
        }
      } catch (_) {}
    });
  }

  void _ingest(Map e, {bool animate = true}) {
    final id = (e['id'] as num).toInt();
    if (_seen.contains(id)) return;
    _seen.add(id);
    if (id > _lastId) _lastId = id;
    if (!mounted) return;
    setState(() {
      _events.add(e);
      if (_events.length > 80) _events.removeAt(0);
      if (e['kind'] == 'gift') {
        final p = Map.from(e['payload'] ?? {});
        final k = '${p['to_id']}';
        _charm[k] = (_charm[k] ?? 0) + ((p['total'] ?? 0) as num).toInt();
      }
    });
    if (!animate) return;
    if (e['kind'] == 'chat' && '${e['text']}'.startsWith('§e:')) {
      final parts = '${e['text']}'.substring(3).split('|');
      _emojiFly(parts.length > 1 ? parts[1] : '', parts[0]);
    }
    if (e['kind'] == 'seats') _loadSeats();
    if (e['kind'] == 'tool') {
      final tp = Map.from(e['payload'] ?? {});
      final v = ((tp['v'] ?? 0) as num).toInt();
      setState(() {
        switch ('${tp['k']}') {
          case 'theme':
            _theme = v.clamp(0, 5);
            break;
          case 'lock':
            _roomLocked = v == 1;
            break;
          case 'clear_chat':
            _events.removeWhere((x) => x['kind'] == 'chat');
            break;
          case 'clear_charm':
            _charm.clear();
            break;
        }
      });
    }
    if (e['kind'] == 'effect') {
      final ef = '${(e['payload'] ?? {})['e']}';
      _msg('${e['name'] ?? ''} ${ef == 'clap' ? '👏' : ef == 'cheer' ? '🎉' : '😂'}');
    }
    if (e['kind'] == 'invite') {
      final ip = Map.from(e['payload'] ?? {});
      if ('${ip['to']}' == _myId && _myId.isNotEmpty) _inviteReceived(e);
    }
    if (e['kind'] == 'music') _music.handle(e, live: true, onChange: () { if (mounted) setState(() {}); });
    if (e['kind'] == 'gift') _fx(e);
    if (e['kind'] == 'join') _entry(e);
    if (e['kind'] == 'kick') {
      final p = Map.from(e['payload'] ?? {});
      if ('${p['target']}' == _myId && _myId.isNotEmpty) _kickedOut();
    }
  }

  void _kickedOut() {
    _room?.disconnect();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: const Directionality(textDirection: TextDirection.rtl, child: Text('اتطردت من الغرفة.')),
        actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('تمام'))],
      ),
    );
  }

  String get _comboName {
    for (final s in _seats) {
      if (s.isMe) return s.name;
    }
    return 'صاحبك';
  }

  /// The Combo button: resend the same luck gift to every occupied mic seat
  /// again, without opening the gift sheet.
  Future<void> _comboTap() async {
    if (_lastLuckGift.isEmpty) return;
    if (demo) {
      setState(() {
        _combo += 1;
        _win += 500;
      });
      return;
    }
    final targets = [for (final s in _seats) if (!s.isMe) s.id];
    if (targets.isEmpty) return;
    setState(() => _combo += 1);
    var gained = 0;
    for (final t in targets) {
      try {
        final r = await Supabase.instance.client.rpc('send_gift', params: {
          'p_receiver': int.parse(t),
          'p_gift': _lastLuckGift,
          'p_qty': 1,
          'p_room': widget.roomId,
        });
        final m = r as Map;
        gained += (m['lucky_payout'] as num).toInt();
        if (m['balance'] != null) _coins = (m['balance'] as num).toInt();
      } catch (_) {
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _win += gained;
      if (_combo >= 10) _congrats = true;
    });
    if (gained > 0) LuckySfx.coin();
    if (_congrats) {
      LuckySfx.win();
      Timer(const Duration(milliseconds: 4200), () {
        if (mounted) setState(() => _congrats = false);
      });
    }
  }

  void _entry(Map e) {
    final key = _fxKey++;
    setState(() => _entries.add({'k': key, 'e': e}));
    final hasFx = (Map.from(e['payload'] ?? {}))['fx'] != null;
    Timer(Duration(milliseconds: hasFx ? 4300 : 2600), () {
      if (mounted) setState(() => _entries.removeWhere((f) => f['k'] == key));
    });
  }

  void _fx(Map e) {
    if (_fxOff) return;
    final p = Map.from(e['payload'] ?? {});
    if (p['icon'] == 'img' && !giftImg.containsKey('${p['gift_id']}')) loadGiftImages().then((_) { if (mounted) setState(() {}); });
    if (p['icon'] == 'custom' && p['gift_id'] != null) {
      final ck = _fxKey++;
      setState(() => _custom.add({'k': ck, 'g': '${p['gift_id']}'}));
      Timer(const Duration(milliseconds: 11500), () {
        if (mounted) setState(() => _custom.removeWhere((f) => f['k'] == ck));
      });
    }
    if (((p['bonus'] ?? 0) as num) > 0 && _luckyBadges.length < 4) {
      final bk = _fxKey++;
      setState(() => _luckyBadges.add(bk));
      Timer(Duration(milliseconds: demo ? 600000 : 2400), () {
        if (mounted) setState(() => _luckyBadges.remove(bk));
      });
    }
    final key = _fxKey++;
    final lucky = ((p['payout'] ?? 0) as num) > 0 && ((p['mult'] ?? 0) as num) >= 2;
    final big = ((p['total'] ?? 0) as num) >= 5000 || ((p['payout'] ?? 0) as num) > 0;
    setState(() {
      _flyers.add({'k': key, 'e': e});
      if (lucky) {
        _marquee = {'k': key, 'e': e};
      } else if (big) {
        _banner = {'k': key, 'e': e};
      }
    });
    if (lucky) {
      final emoji = giftEmoji('${p['icon']}');
      final img = p['icon'] == 'img' ? giftImg['${p['gift_id']}'] : null;
      final mult = ((p['mult'] ?? 0) as num).toInt();
      _lastLuckGift = '${p['gift_id']}';
      _lastLuckEmoji = emoji;
      _lastLuckImage = img;
      LuckySfx.whoosh();
      setState(() {
        _launch = {'k': key, 'emoji': emoji, 'image': img};
        if (mult > _multReached) _multReached = mult;
      });
      Timer(const Duration(milliseconds: 850), () {
        if (!mounted) return;
        LuckySfx.coin();
        setState(() {
          _launch = null;
          _burst = {'k': key, 'emoji': emoji, 'image': img};
        });
      });
      Timer(const Duration(milliseconds: 2950), () {
        if (mounted && _burst != null && _burst!['k'] == key) setState(() => _burst = null);
      });
      Timer(Duration(milliseconds: demo ? 600000 : 5400), () {
        if (mounted && _marquee != null && _marquee!['k'] == key) setState(() => _marquee = null);
      });
    }
    Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _flyers.removeWhere((f) => f['k'] == key));
    });
    if (big) {
      Timer(const Duration(milliseconds: 4200), () {
        if (mounted && _banner != null && _banner!['k'] == key) setState(() => _banner = null);
      });
    }
  }

  void _refresh() {
    final room = _room;
    if (room == null || !mounted) return;
    final seatedIds = {for (final r in _dbSeats.values) '${r['public_id']}'};
    final all = <lk.Participant>[
      if (room.localParticipant != null) room.localParticipant!,
      for (final rp in room.remoteParticipants.values)
        if (!_ghosts.contains(rp.identity) || seatedIds.contains(rp.identity)) rp,
    ];
    lk.TrackPublication? micPub(lk.Participant p) => p.getTrackPublicationBySource(lk.TrackSource.microphone);
    final onMic = all.where((p) => micPub(p) != null).toList();
    final myPub = room.localParticipant == null ? null : micPub(room.localParticipant!);
    final byId = {for (final p in all) p.identity: p};
    final slotN = widget.seats;
    final slots = List<SeatInfo?>.filled(slotN, null);
    final locked = <int>{};
    var inDb = false;
    if (_dbLoaded) {
      _dbSeats.forEach((idx, row) {
        if (idx < 0 || idx >= slotN) return;
        if (row['locked'] == true) {
          locked.add(idx);
          return;
        }
        final id = '${row['public_id']}';
        final p = byId[id];
        final nm = (p != null && p.name.isNotEmpty) ? p.name : '${(_prof[id] ?? {})['display_name'] ?? id}';
        final mine = id == _myId;
        if (mine) inDb = true;
        slots[idx] = SeatInfo(id, nm, speaking: p?.isSpeaking ?? false, muted: p == null ? true : (micPub(p)?.muted ?? true), isMe: mine);
      });
      if (!inDb && myPub != null) {
        room.localParticipant?.setMicrophoneEnabled(false);
      }
    }
    setState(() {
      if (_dbLoaded) {
        _micOn = inDb;
        _muted = myPub == null ? true : (myPub.muted);
        _slotInfo = slots;
        _lockedSet = locked;
        _seats = [for (final x in slots) if (x != null) x];
        _listeners = all.length - _seats.length;
        _here = [for (final x in _seats) x.id, for (final p in all) if (!_seats.any((s) => s.id == p.identity)) p.identity];
      } else {
        _micOn = myPub != null;
        _muted = myPub?.muted ?? false;
        _seats = [
          for (final p in onMic.take(widget.seats))
            SeatInfo(p.identity, p.name.isEmpty ? p.identity : p.name,
                speaking: p.isSpeaking, muted: micPub(p)?.muted ?? false, isMe: p is lk.LocalParticipant)
        ];
        _listeners = all.length - _seats.length;
        _here = [for (final x in _seats) x.id, for (final p in all) if (!_seats.any((s) => s.id == p.identity)) p.identity];
      }
    });
    _loadProfiles([for (final p in all) p.identity, for (final x in _seats) x.id]);
  }

  Future<void> _loadStrip() async {
    await _loadRoomBannerFlag();
    final b = await loadBanners();
    if (!mounted) return;
    setState(() => _stripBanners = b.where((x) => x.active).toList());
    _loadRocket();
  }

  Future<void> _loadRocket() async {
    if (demo) {
      if (mounted) {
        setState(() {
          _rkTotal = 121761;
          _rkTarget = 500000;
          _rkLevel = 2;
        });
      }
      return;
    }
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_rocket_state', params: {'p_room': widget.roomId}) as Map);
      if (!mounted) return;
      final launched = r['launched'] == true;
      final justLaunched = launched && !_rkLaunched && !_rkPlayed;
      setState(() {
        _rkTotal = (r['total'] as num?)?.toInt() ?? 0;
        _rkTarget = (r['target'] as num?)?.toInt() ?? 500000;
        _rkLevel = (r['level'] as num?)?.toInt() ?? 1;
        _rkLaunched = launched;
      });
      if (justLaunched) {
        _rkPlayed = true;
        if (mounted) setState(() => _rocketFx = true);
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) setState(() => _rocketFx = false);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSeats() async {
    if (demo) return;
    try {
      final rows = await Supabase.instance.client.from('room_seats').select('idx,public_id,locked,muted').eq('room_id', widget.roomId);
      _dbSeats
        ..clear()
        ..addAll({for (final r in rows) (r['idx'] as num).toInt(): Map.from(r)});
      _seatMuted.clear();
      for (final r in rows) {
        _seatMuted[(r['idx'] as num).toInt()] = r['muted'] == true;
      }
      _dbLoaded = true;
      _refresh();
    } catch (e) {
      dlog('seats: $e');
    }
  }

  Future<bool> _takeSeat(int idx) async {
    try {
      await Supabase.instance.client.rpc('take_seat', params: {'p_room': widget.roomId, 'p_idx': idx});
      await _loadSeats();
      return true;
    } catch (e) {
      final t = e.toString();
      if (t.contains('follow required')) {
        await _followDialog();
      } else if (t.contains('locked')) {
        _msg('المايك ده مقفول');
      } else if (t.contains('taken')) {
        _msg('المايك ده فيه حد');
      } else {
        _msg('مقدرناش نقعدك على المايك');
      }
      await _loadSeats();
      return false;
    }
  }

  Future<void> _loadFollow() async {
    if (demo || _ownerPid == 0) return;
    try {
      final r = await Supabase.instance.client.rpc('profile_card', params: {'p_public': _ownerPid});
      if (mounted && r != null) setState(() => _following = r['i_follow'] == true);
    } catch (_) {}
  }

  Future<void> _toggleFollow() async {
    if (_followBusy || _ownerPid == 0) return;
    final on = !_following;
    setState(() {
      _following = on;
      _followBusy = true;
    });
    if (!demo) {
      try {
        await Supabase.instance.client.rpc('follow_user', params: {'p_public': _ownerPid, 'p_on': on});
      } catch (_) {
        if (mounted) {
          setState(() => _following = !on);
          _msg('مقدرناش نتابع');
        }
      }
    }
    if (mounted) {
      setState(() => _followBusy = false);
      _msg(on ? 'تابعت الغرفة ✅' : 'لغيت المتابعة');
    }
  }

  Widget _followHeart() => InkWell(
        onTap: _toggleFollow,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: _following ? null : G.metalGrad,
            color: _following ? const Color(0xFF140E08) : null,
            border: Border.all(color: const Color(0xFFFFE9A8), width: 1.4),
            boxShadow: G.glow(blur: 12, opacity: _following ? .25 : .55),
          ),
          child: Icon(_following ? Icons.favorite : Icons.favorite_border,
              color: _following ? const Color(0xFFFFD700) : const Color(0xFF3A2400), size: 19),
        ),
      );

  Widget _hereStrip() {
    if (_here.isEmpty) return const SizedBox.shrink();
    final show = _here.take(9).toList();
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: EdgeInsets.zero,
        itemCount: show.length,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final pr = _prof[show[i]] ?? const <String, dynamic>{};
          final url = pr['avatar_url'] as String?;
          return Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A1A),
              border: Border.all(color: G.gold.withOpacity(.85), width: 1.3),
              boxShadow: G.glow(blur: 6, opacity: .25),
            ),
            child: ClipOval(
              child: url != null && url.isNotEmpty
                  ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 17, color: G.goldBright))
                  : const Icon(Icons.person, size: 17, color: G.goldBright),
            ),
          );
        },
      ),
    );
  }

  Future<void> _followDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لازم تتابع الغرفة'),
          content: const Text('علشان تطلع على المايك لازم تتابع صاحب الغرفة الأول.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لاحقا')),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await Supabase.instance.client.rpc('follow_user', params: {'p_public': _ownerPid, 'p_on': true});
                  _msg('تابعت الغرفة ✅ اضغط على المايك تاني');
                } catch (_) {
                  _msg('مقدرناش نتابع');
                }
              },
              child: const Text('تابع'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sitAt(int idx) async {
    if (demo) {
      setState(() => _micOn = true);
      return;
    }
    final room = _room;
    if (room == null) {
      _msg('لسه بيتوصل. استنى ثانية.');
      return;
    }
    if (_micOn) {
      await _takeSeat(idx);
      return;
    }
    final st = await Permission.microphone.request();
    if (!st.isGranted) {
      _msg('لازم تسمح للمايك من إعدادات الموبايل');
      if (st.isPermanentlyDenied) await openAppSettings();
      return;
    }
    if (!await _takeSeat(idx)) return;
    try {
      await room.localParticipant?.setMicrophoneEnabled(!(_seatMuted[idx] == true));
    } catch (_) {}
    _refresh();
  }

  int? _firstFree() {
    for (var i = 0; i < widget.seats; i++) {
      if (_dbSeats[i] == null) return i;
    }
    return null;
  }

  void _slotTap(int i) {
    final s = i < _slotInfo.length ? _slotInfo[i] : null;
    if (s != null) {
      _seatMenu(s, idx: i);
      return;
    }
    final locked = _lockedSet.contains(i);
    final muted = _seatMuted[i] == true;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 44, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 4), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              child: Row(children: [
                const Icon(Icons.mic, color: gold, size: 20),
                const SizedBox(width: 8),
                Text('مايك ${i + 1}${locked ? ' (مقفول)' : ''}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
            ),
            if (_host && locked)
              _micRow(Icons.lock_open, 'فتح المايك', () {
                Navigator.pop(ctx);
                if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': i, 'p_locked': false}, 'اتفتح المايك');
              }),
            if (!locked || _host)
              _micRow(Icons.mic, _micOn ? 'انقل نفسك هنا' : 'الطلوع على المايك', () async {
                Navigator.pop(ctx);
                if (locked && _host && !demo) {
                  try {
                    await Supabase.instance.client.rpc('set_seat_lock', params: {'p_room': widget.roomId, 'p_idx': i, 'p_locked': false});
                  } catch (_) {}
                }
                _sitAt(i);
              }),
            if (_host)
              _micRow(Icons.person_add_alt_1, 'دعوة للمايك', () {
                Navigator.pop(ctx);
                _inviteSheet(i);
              }),
            if (_host && !locked)
              _micRow(Icons.lock, 'قفل المايك', () {
                Navigator.pop(ctx);
                if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': i, 'p_locked': true}, 'اتقفل المايك');
              }),
            if (!_host && locked)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Align(alignment: Alignment.centerRight, child: Text('المايك ده مقفول من صاحب الغرفة', style: TextStyle(color: Colors.white60))),
              ),
            _micRow(Icons.close, 'إلغاء', () => Navigator.pop(ctx)),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Widget _micRow(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white10))),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(.14), border: Border.all(color: gold.withOpacity(.6))),
            child: Icon(icon, color: gold, size: 18),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
        ]),
      ),
    );
  }

  Future<void> _toggleSeatMute(int i) async {
    final v = !(_seatMuted[i] == true);
    setState(() => _seatMuted[i] = v);
    if (demo) {
      _msg(v ? 'اتكتم المايك' : 'اتفتح الصوت');
      return;
    }
    try {
      await Supabase.instance.client.rpc('set_seat_mute', params: {'p_room': widget.roomId, 'p_idx': i, 'p_muted': v});
      _msg(v ? 'اتكتم المايك' : 'اتفتح الصوت');
    } catch (_) {
      _msg('مقدرناش نغير الكتم');
    }
  }

  void _inviteSheet(int idx) {
    final room = _room;
    final people = <MapEntry<String, String>>[];
    if (room != null) {
      for (final p in room.remoteParticipants.values) {
        if (_dbSeats.values.any((r) => '${r['public_id']}' == p.identity)) continue;
        people.add(MapEntry(p.identity, p.name.isEmpty ? p.identity : p.name));
      }
    }
    if (demo) people.addAll([const MapEntry('10015', 'أحمد'), const MapEntry('10021', 'سارة'), const MapEntry('10033', 'منى')]);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ListView(shrinkWrap: true, padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom), children: [
            ListTile(title: Text('ادعي حد لمايك ${idx + 1}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (people.isEmpty) const ListTile(title: Text('مفيش حد تاني في الغرفة', style: TextStyle(color: Colors.white60))),
            for (final x in people)
              ListTile(
                leading: const Icon(Icons.person, color: gold),
                title: Text(x.value),
                subtitle: Text('ID ${x.key}'),
                onTap: () {
                  Navigator.pop(ctx);
                  final pid = int.tryParse(x.key);
                  if (pid != null) _rpc('invite_to_seat', {'p_room': widget.roomId, 'p_idx': idx, 'p_public_id': pid}, 'الدعوة اتبعتت');
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'أو اكتب ID الصديق واضغط إرسال', isDense: true, border: OutlineInputBorder()),
                onSubmitted: (v) {
                  Navigator.pop(ctx);
                  final pid = int.tryParse(v.trim());
                  if (pid != null) _rpc('invite_to_seat', {'p_room': widget.roomId, 'p_idx': idx, 'p_public_id': pid}, 'الدعوة اتبعتت');
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _moveSheet(SeatInfo s) {
    int? from;
    _dbSeats.forEach((k, v) {
      if ('${v['public_id']}' == s.id) from = k;
    });
    final free = [for (var i = 0; i < widget.seats; i++) if (_dbSeats[i] == null || _dbSeats[i]!['public_id'] == null) i];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ListView(shrinkWrap: true, children: [
            ListTile(title: Text('انقل ${s.name} لمايك', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (free.isEmpty || from == null) const ListTile(title: Text('مفيش مايك فاضي', style: TextStyle(color: Colors.white60))),
            if (from != null)
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final i in free)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ActionChip(
                      backgroundColor: gold,
                      label: Text('${i + 1}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        if (demo) return;
                        await _rpc('move_seat', {'p_room': widget.roomId, 'p_from': from, 'p_to': i}, 'اتنقل');
                        _loadSeats();
                      },
                    ),
                  ),
              ]),
          ]),
        ),
      ),
    );
  }

  void _inviteReceived(Map e) {
    final p = Map.from(e['payload'] ?? {});
    final idx = ((p['idx'] ?? 0) as num).toInt();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('دعوة للمايك 🎤'),
          content: Text('${e['name'] ?? 'صاحب الغرفة'} بيدعيك تطلع على المايك ${idx + 1}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('رفض')),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _sitAt(idx);
              },
              child: const Text('قبول'),
            ),
          ],
        ),
      ),
    );
  }


  Future<void> _loadProfiles(List<String> ids) async {
    final need = [for (final i in ids) if (!_prof.containsKey(i) && int.tryParse(i) != null) int.parse(i)];
    if (need.isEmpty) return;
    for (final i in need) {
      _prof['$i'] = {};
    }
    try {
      final rows = await Supabase.instance.client.from('profiles').select('public_id,display_name,vip_level,avatar_url').inFilter('public_id', need);
      if (!mounted) return;
      setState(() {
        for (final r in rows) {
          _prof['${r['public_id']}'] = Map.from(r);
        }
      });
    } catch (_) {}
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
        if (_dbLoaded && _firstFree() == null) {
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
        if (_dbLoaded && !await _takeSeat(_firstFree() ?? 0)) return;
      }
      await dlog('mic: seated=$_micOn muted=$_muted');
      final lp = room.localParticipant;
      final pub = lp?.getTrackPublicationBySource(lk.TrackSource.microphone);
      if (pub == null) {
        await lp?.setMicrophoneEnabled(true);
      } else if (pub is lk.LocalTrackPublication) {
        if (pub.muted) {
          await pub.unmute();
        } else {
          await pub.mute();
        }
      }
      await dlog('mic: done');
      _refresh();
    } catch (e) {
      await dlog('mic: error $e');
      _msg('المايك فيه مشكلة: ${e.toString().length > 100 ? e.toString().substring(0, 100) : e}');
    }
  }

  Future<void> _leaveSeat() async {
    if (demo) {
      setState(() => _micOn = false);
      return;
    }
    try {
      await _room?.localParticipant?.setMicrophoneEnabled(false);
      await Supabase.instance.client.rpc('leave_seat', params: {'p_room': widget.roomId});
      await _loadSeats();
      _msg('نزلت من المايك');
    } catch (_) {}
  }

  static const _emojiList = ['😂', '😍', '🔥', '👏', '😎', '🥳', '😭', '🤣', '❤️', '🌹', '👍', '😮'];

  void _emojiPicker() {
    if (!_micOn) {
      _msg('الإيموجي المتحرك للي على المايك بس');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
            for (final e in _emojiList)
              InkWell(
                onTap: () async {
                  Navigator.pop(ctx);
                  if (demo) {
                    _emojiFly('${_myId.isEmpty ? '' : _myId}', e);
                    return;
                  }
                  try {
                    await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': '§e:$e|$_myId'});
                  } catch (_) {}
                },
                child: Text(e, style: const TextStyle(fontSize: 38)),
              ),
          ]),
        ),
      ),
    );
  }

  void _emojiFly(String who, String emo) {
    final key = _fxKey++;
    setState(() => _emojis.add({'k': key, 'who': who, 'e': emo}));
    Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _emojis.removeWhere((f) => f['k'] == key));
    });
  }

  Future<void> _toggleSpeaker() async {
    final v = !_speakerOn;
    try {
      if (!demo) await lk.Hardware.instance.setSpeakerphoneOn(v);
    } catch (_) {}
    setState(() => _speakerOn = v);
  }

  Future<void> _sendChat() async {
    final t = _chat.text.trim();
    if (t.isEmpty) return;
    _chat.clear();
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': t});
    } catch (e) {
      _msg(e.toString().contains('kicked') ? 'اتطردت من الغرفة' : 'مقدرناش نبعت الرسالة');
    }
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  List<GiftTarget> _targets() {
    final mics = {for (final s in _seats) s.id};
    if (demo) {
      return [for (final s in _seats) if (!s.isMe) GiftTarget(s.id, s.name, onMic: true)];
    }
    return [
      for (final p in _room?.remoteParticipants.values ?? <lk.RemoteParticipant>[])
        GiftTarget(p.identity, p.name.isEmpty ? p.identity : p.name, onMic: mics.contains(p.identity)),
      if (_room?.localParticipant != null) GiftTarget(_room!.localParticipant!.identity, 'أنا', onMic: mics.contains(_room!.localParticipant!.identity), isMe: true),
    ];
  }

  void _gifts({List<GiftTarget>? only}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110C),
      barrierColor: Colors.black54,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => GiftSheet(roomId: widget.roomId, coins: _coins, targets: only ?? _targets()),
    ).then((_) async {
      if (demo) return;
      try {
        final c = Supabase.instance.client;
        final w = await c.from('wallets').select().eq('user_id', c.auth.currentUser!.id).single();
        if (mounted) setState(() => _coins = (w['balance'] as num).toInt());
      } catch (_) {}
    });
  }

  Future<void> _rpc(String fn, Map<String, dynamic> p, String ok) async {
    try {
      await Supabase.instance.client.rpc(fn, params: p);
      _msg(ok);
    } catch (e) {
      dlog('rpc $fn: $e');
      _msg('مينفعش: ${e.toString().length > 80 ? e.toString().substring(0, 80) : e}');
    }
  }

  void _seatMenu(SeatInfo s, {int? idx}) {
    final nm = s.name;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text('$nm  (ID ${s.id})', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (!s.isMe || _admin)
              ListTile(
                leading: const Icon(Icons.card_giftcard, color: gold),
                title: const Text('ابعت هدية'),
                onTap: () {
                  Navigator.pop(ctx);
                  _gifts(only: [GiftTarget(s.id, nm)]);
                },
              ),
            if (s.isMe)
              ListTile(
                leading: Icon(_muted ? Icons.mic : Icons.mic_off, color: gold),
                title: Text(_muted ? 'افتح المايك' : 'اكتم المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleMic();
                },
              ),
            if (s.isMe)
              ListTile(
                leading: const Icon(Icons.arrow_downward, color: gold),
                title: const Text('انزل من المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _leaveSeat();
                },
              ),
            if (_host && idx != null)
              ListTile(
                leading: Icon((_seatMuted[idx] == true) ? Icons.volume_up : Icons.mic_off, color: gold),
                title: Text((_seatMuted[idx] == true) ? 'إلغاء كتم المايك' : 'كتم المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleSeatMute(idx);
                },
              ),
            if (_host && idx != null)
              ListTile(
                leading: const Icon(Icons.lock, color: gold),
                title: const Text('قفل المايك (بينزل اللي عليه)'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': idx, 'p_locked': true}, 'اتقفل المايك');
                },
              ),
            if (_host && !s.isMe)
              ListTile(
                leading: const Icon(Icons.swap_horiz, color: gold),
                title: const Text('انقله لمايك فاضي'),
                onTap: () {
                  Navigator.pop(ctx);
                  _moveSheet(s);
                },
              ),
            ListTile(
              leading: const Icon(Icons.person, color: gold),
              title: const Text('الملف الشخصي'),
              onTap: () {
                Navigator.pop(ctx);
                openProfile(context, int.tryParse(s.id) ?? 0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email, color: gold),
              title: const Text('منشن في الشات'),
              onTap: () {
                Navigator.pop(ctx);
                _chat.text = '${_chat.text}@$nm ';
                _chat.selection = TextSelection.collapsed(offset: _chat.text.length);
              },
            ),
            if (!s.isMe)
              ListTile(
                leading: const Icon(Icons.chat, color: gold),
                title: const Text('رسالة خاصة'),
                onTap: () {
                  Navigator.pop(ctx);
                  openDm(context, int.parse(s.id), nm);
                },
              ),
            if (_host && !s.isMe && idx != null)
              ListTile(
                leading: const Icon(Icons.mic_off, color: Colors.redAccent),
                title: const Text('نزّله من المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('kick_seat', {'p_room': widget.roomId, 'p_idx': idx}, 'اتنزل');
                },
              ),
            if (_host && !s.isMe)
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                title: const Text('اطرده من الغرفة (ساعة)'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('kick_user', {'p_room': widget.roomId, 'p_public_id': int.parse(s.id), 'p_minutes': 60}, 'اتطرد');
                },
              ),
            if (_admin && !s.isMe)
              ListTile(
                leading: const Icon(Icons.block, color: Colors.redAccent),
                title: const Text('حظره من التطبيق'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('ban_user', {'p_public_id': int.parse(s.id), 'p_banned': true}, 'اتحظر');
                },
              ),
          ]),
        ),
      ),
    );
  }

  @override
  void dispose() {
    clearMinimized(widget.roomId);
    _presence?.cancel();
    if (!demo) Supabase.instance.client.rpc('room_leave', params: {'p_room': widget.roomId}).then((_) {}, onError: (_) {});
    _poll?.cancel();
    _rkTimer?.cancel();
    _stripTimer?.cancel();
    _music.dispose();
    _ch?.unsubscribe();
    _chat.dispose();
    _chatNode.dispose();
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

  Widget _circleBtn(IconData i, VoidCallback f, {bool on = false, Color? color}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46, height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : Colors.black45, border: Border.all(color: gold, width: 1.4)),
          child: Icon(i, color: on ? Colors.black : (color ?? gold), size: 24),
        ),
      );

  Widget _eventLine(Map e) {
    final k = e['kind'];
    final n = '${e['name'] ?? ''}';
    final p = Map.from(e['payload'] ?? {});
    Widget t;
    if (k == 'chat' && '${e['text']}'.startsWith('§e:')) {
      return const SizedBox.shrink();
    }
    if (k == 'chat') {
      final me = '${_prof[_myId]?['display_name'] ?? ''}';
      final mention = me.isNotEmpty && '${e['text']}'.contains('@$me');
      final bub = bubbleColors('${p['bubble'] ?? ''}');
      t = Text.rich(TextSpan(children: [WidgetSpan(alignment: PlaceholderAlignment.middle, child: RoleBadge(e['user_id'])), TextSpan(text: '$n: ', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)), TextSpan(text: '${e['text']}', style: mention ? const TextStyle(color: Color(0xFFFFE08A), fontWeight: FontWeight.bold) : null)]));
    } else if (k == 'join') {
      final lv = ((p['vip'] ?? 0) as num).toInt();
      t = Text.rich(TextSpan(children: [
        const TextSpan(text: 'مرحباً '),
        TextSpan(text: n, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
        TextSpan(text: '  Lv$lv · ${rankName(lv)}  ', style: TextStyle(color: rankColor(lv), fontSize: 11, fontWeight: FontWeight.bold)),
        const TextSpan(text: 'دخل الغرفة'),
      ]));
    } else if (k == 'gift') {
      t = Text.rich(TextSpan(children: [
        TextSpan(text: n, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
        TextSpan(text: ' أهدى ${p['to_name']} ${giftEmoji('${p['icon']}')} ${p['gift_name']} ×${p['qty']}'),
      ]));
    } else if (k == 'kick') {
      t = const Text('تم طرد عضو من الغرفة', style: TextStyle(color: Colors.redAccent));
    } else {
      return const SizedBox.shrink();
    }
    final canDel = k == 'chat' && !demo && ('${e['user_id']}' == '$_myId' || _admin || _host);
    final row = Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: k == 'chat' && bubbleColors('${p['bubble'] ?? ''}') != null ? null : Colors.black45,
            gradient: k == 'chat' && bubbleColors('${p['bubble'] ?? ''}') != null ? LinearGradient(colors: bubbleColors('${p['bubble'] ?? ''}')!) : null,
            borderRadius: BorderRadius.circular(14)),
        child: DefaultTextStyle(style: const TextStyle(fontSize: 13, color: Colors.white), child: t),
      ),
    );
    if (!canDel) return row;
    return GestureDetector(onLongPress: () => _deleteMsg(e), child: row);
  }

  Future<void> _deleteMsg(Map e) async {
    final id = e['id'];
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('مسح الرسالة'),
          content: const Text('الرسالة هتتشال عند كل اللي في الغرفة. متأكد؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('مسح')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.rpc('delete_room_message', params: {'p_event': id});
      if (mounted) setState(() => _events.removeWhere((x) => x['id'] == id));
    } catch (_) {
      if (mounted) _msg('مقدرناش نمسح الرسالة');
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final slots = widget.seats;
    Widget tile(int i) {
      final body = i < slots
          ? (_dbLoaded || demo ? _slotW(i) : (i < _seats.length ? _seat(_seats[i]) : _empty(i + 1)))
          : _empty(i + 1);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text('No.$i',
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFE9A8))),
        body,
      ]);
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFF060504),
      body: Stack(children: [
        Positioned(top: -80, left: -60, child: Container(width: 260, height: 260, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [gold.withOpacity(.20), Colors.transparent])))),
        Positioned(bottom: 120, right: -80, child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFF8A3D).withOpacity(.20), Colors.transparent])))),
        SafeArea(
          child: Column(children: [
            if (_status.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                child: Text(_status, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ),
            Expanded(
              child: RoomSkin(
                title: widget.name,
                sub: 'ID: ${_ownerPid == 0 ? '—' : _ownerPid}',
                trophy: _coins,
                mics: [for (var i = 1; i <= 10; i++) tile(i)],
                panel: _panel == null ? null : _panelBody(),
                onPower: () => Navigator.pop(context),
                onBack: () => Navigator.pop(context),
                onSpeakerTop: () => _togglePanel('speaker'),
                onSearch: () => _inviteSheet(1),
                onBanner: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen())),
                onRocket: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RocketScreen(roomId: widget.roomId, roomName: widget.name))),
                onGame: () => openGamesSheet(context, roomId: widget.roomId, roomName: widget.name),
                onGift: _gifts,
                onTools: () => _togglePanel('tools'),
                onDms: _openDms,
                onEmoji: _emojiPicker,
                onSpeaker: () => _togglePanel('speaker'),
                chat: _chat,
                onSend: () => _sendChat(),
              ),
            ),
          ]),
        ),
        for (final f in _entries) (Map.from((f['e'] as Map)['payload'] ?? {}))['fx'] != null ? FxEntrance(key: ValueKey('e${f['k']}'), e: f['e'] as Map) : _Entrance(key: ValueKey('e${f['k']}'), e: f['e'] as Map),
        for (final f in _custom) CustomGiftFx(key: ValueKey('c${f['k']}'), giftId: f['g'] as String),
        for (final f in _flyers) _GiftFlyer(key: ValueKey(f['k']), e: f['e'] as Map),
        for (final b in _luckyBadges) LuckyBadgeSpread(key: ValueKey('lb$b')),
        if (_banner != null) _GoldBanner(key: ValueKey('b${_banner!['k']}'), e: _banner!['e'] as Map),
        if (_marquee != null)
          _LuckyMarquee(
            key: ValueKey('mq${_marquee!['k']}'),
            e: _marquee!['e'] as Map,
            prof: _prof['${((_marquee!['e'] as Map)['payload'] ?? {})['to_id']}'] ?? const {},
          ),
        if (_rocketFx) RocketFlight(level: _rkLevel, onDone: () => setState(() => _rocketFx = false)),
        if (_launch != null)
          GiftLaunchFx(key: ValueKey('lf${_launch!['k']}'), emoji: '${_launch!['emoji']}', image: _launch!['image'] as String?),
        Positioned(top: 6, left: 0, right: 0, child: Center(child: MultiplierShields(reached: _multReached))),
        if (_win > 0) Positioned(left: 10, top: 96, child: WinBar(amount: _win)),
        if (_combo > 0 && _lastLuckGift.isNotEmpty)
          Positioned(left: 12, bottom: 132, child: ComboButton(combo: _combo, onTap: _comboTap)),
        if (_congrats) Positioned(left: 0, right: 0, bottom: 214, child: CongratsBanner(name: _comboName, mult: _multReached < 10 ? 10 : _multReached)),
      ]),
    );
  }




  Widget _hostCard() {
    final x = _slotInfo.isNotEmpty ? _slotInfo[0] : null;
    final pr = x != null ? (_prof[x.id] ?? {}) : <String, dynamic>{};
    final url = pr['avatar_url'] as String?;
    return GestureDetector(
      onTap: () => x != null ? _seatMenu(x) : _slotTap(0),
      child: SizedBox(
        height: 98,
        child: Stack(alignment: Alignment.topCenter, children: [
          // gold arch
          Positioned(
            top: 4,
            left: 34,
            right: 34,
            bottom: -60,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(200)),
                border: Border(top: BorderSide(color: G.gold.withOpacity(.65), width: 1.6), left: BorderSide(color: G.gold.withOpacity(.35), width: 1.2), right: BorderSide(color: G.gold.withOpacity(.35), width: 1.2)),
              ),
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 2),
            GoldAvatar(url: url, size: 50, crown: true),
            const SizedBox(height: 1),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: G.vipGrad,
                  boxShadow: G.glow(blur: 8, opacity: .45),
                ),
                child: const Text('المضيف', style: TextStyle(fontFamily: 'Cairo', fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF4A2E00))),
              ),
              const SizedBox(width: 5),
              Text(x?.name ?? 'المضيف', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ]),
        ]),
      ),
    );
  }


  Future<void> _loadRoomBannerFlag() async {
    if (demo) return;
    try {
      final v = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_banner'});
      if (mounted) setState(() => _roomBannerOn = (v == '1' || v == 1 || v == true));
      try {
        final r = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_rocket'});
        if (mounted) setState(() => _rocketOn = (r == '1' || r == 1 || r == true));
      } catch (_) {}
    } catch (_) {
      if (mounted) setState(() => _roomBannerOn = false);
    }
  }

  Future<void> _setRoomCover() async {
    if (demo) {
      _msg('رفع غلاف الغرفة شغال في النسخة الحقيقية');
      return;
    }
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1000, maxHeight: 1000, imageQuality: 72);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      _msg('الصورة كبيرة (أكتر من ٢ ميجا). اختار صورة أصغر');
      return;
    }
    try {
      final c = Supabase.instance.client;
      final path = '${c.auth.currentUser!.id}/roomcover_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await c.storage.from('avatars').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      final url = c.storage.from('avatars').getPublicUrl(path);
      await c.from('rooms').update({'cover_url': url}).eq('id', widget.roomId);
      if (mounted) {
        setState(() => _roomCover = url);
        _msg('غلاف الغرفة اتغير ✅');
      }
    } catch (_) {
      if (mounted) _msg('مقدرناش نغير الغلاف (لازم تكون صاحب الغرفة)');
    }
  }

  Widget _roomBanner() => Container(
        height: 108,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: (_roomCover != null && _roomCover!.isNotEmpty)
              ? null
              : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF1B1550), G.purple, Color(0xFF05030F)]),
          image: (_roomCover != null && _roomCover!.isNotEmpty)
              ? DecorationImage(image: NetworkImage(_roomCover!), fit: BoxFit.cover)
              : null,
          border: Border.all(color: G.gold.withOpacity(.85), width: 1.6),
          boxShadow: G.glow(blur: 16, opacity: .45),
        ),
        child: Stack(children: [
          if (_roomCover != null && _roomCover!.isNotEmpty)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft,
                      colors: [Colors.black.withOpacity(.80), Colors.black.withOpacity(.28)]),
                ),
              ),
            ),
          if (_canCover)
            Positioned(
              left: 8,
              top: 8,
              child: InkWell(
                onTap: _setRoomCover,
                customBorder: const CircleBorder(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black54, border: Border.all(color: G.gold.withOpacity(.9), width: 1.2)),
                  child: const Icon(Icons.photo_camera, size: 16, color: G.goldBright),
                ),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: RadialGradient(center: const Alignment(0, -.1), radius: .9, colors: [Colors.white.withOpacity(.18), Colors.transparent]),
              ),
            ),
          ),
          Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.mic, size: 40, color: G.goldBright,
                  shadows: [Shadow(color: G.gold, blurRadius: 18), Shadow(color: Colors.white.withOpacity(.8), blurRadius: 6)]),
            ]),
          ),
          Positioned(
            right: 14,
            top: 0,
            bottom: 0,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(widget.name, style: G.title(18)),
              const SizedBox(height: 2),
              const Text('أهلا بيكم في أتلو', style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: Color(0xFFD9D2FF))),
            ]),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: G.blueGrad,
                border: Border.all(color: G.gold.withOpacity(.9), width: 1.2),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.people, size: 13, color: G.goldBright),
                const SizedBox(width: 4),
                Text('$_listeners', style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ),
          ),
        ]),
      );

  void _togglePanel(String p) {
    setState(() => _panel = (_panel == p) ? null : p);
    if (p == 'dms' && _panel == 'dms') _loadDms();
  }

  Future<void> _loadDms() async {
    if (demo) {
      if (mounted) {
        setState(() {
          _dmsLoading = false;
          _dms = [
            {'pid': 10015, 'name': 'أحمد', 'text': 'أهلاً يا محمد', 'unread': 2},
            {'pid': 10021, 'name': 'سارة', 'text': 'تمام شكراً', 'unread': 0},
          ];
        });
      }
      return;
    }
    setState(() => _dmsLoading = true);
    try {
      final c = Supabase.instance.client;
      final me = c.auth.currentUser!.id;
      final rows = await c.from('dms').select().order('id', ascending: false).limit(200);
      final last = <String, Map>{};
      final unread = <String, int>{};
      for (final r in rows) {
        final peer = r['from_id'] == me ? r['to_id'] as String : r['from_id'] as String;
        last.putIfAbsent(peer, () => Map.from(r));
        if (r['to_id'] == me && r['read'] != true) unread[peer] = (unread[peer] ?? 0) + 1;
      }
      List<Map> out = [];
      if (last.isNotEmpty) {
        final ps = await c.from('profiles').select('id,public_id,display_name,avatar_url').inFilter('id', last.keys.toList());
        for (final p in ps) {
          out.add({
            'pid': p['public_id'],
            'name': p['display_name'],
            'avatar': p['avatar_url'],
            'text': last[p['id']]!['text'],
            'unread': unread[p['id']] ?? 0,
            'id': last[p['id']]!['id'],
          });
        }
        out.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
      }
      if (mounted) setState(() {
        _dms = out;
        _dmsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _dmsLoading = false);
    }
  }

  Future<void> _applyVol(double v) async {
    setState(() => _vol = v);
    final on = v > 0.01;
    if (on != _speakerOn) {
      setState(() => _speakerOn = on);
      if (!demo) {
        try { await lk.Hardware.instance.setSpeakerphoneOn(on); } catch (_) {}
      }
    }
  }

  Widget _panelBody() {
    const titles = {
      'gift': 'الهدايا',
      'tools': 'أدوات الغرفة',
      'dms': 'الرسائل',
      'chat': 'دردشة الغرفة',
      'emoji': 'الإيموجي',
      'mic': 'المايك',
      'speaker': 'الصوت',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1109).withOpacity(.97),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gold.withOpacity(.55), width: 1.2),
        boxShadow: [BoxShadow(color: gold.withOpacity(.18), blurRadius: 18)],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 6, 0),
          child: Row(children: [
            Text(titles[_panel] ?? '', style: G.title(14)),
            const Spacer(),
            InkWell(
              onTap: () => setState(() => _panel = null),
              customBorder: const CircleBorder(),
              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: Color(0xFFFFE08A))),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(14), child: _panelContent())),
      ]),
    );
  }

  Widget _panelContent() {
    switch (_panel) {
      case 'gift':
        return GiftSheet(roomId: widget.roomId, coins: _coins, targets: _targets());
      case 'tools':
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
          child: Wrap(spacing: 2, runSpacing: 14, alignment: WrapAlignment.center, children: [
            _toolTile(_speakerOn ? Icons.volume_up : Icons.volume_off, 'كتم الغرفة', _toggleSpeaker, on: !_speakerOn),
            _toolTile(Icons.back_hand, 'تصفيق', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'clap'}, '👏') : null),
            _toolTile(Icons.celebration, 'هتاف', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'cheer'}, '🎉') : null),
            _toolTile(Icons.sentiment_very_satisfied, 'ضحك', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'laugh'}, '😂') : null),
            _toolTile(Icons.palette, 'سمة الغرفة', _themePicker),
            _toolTile(_roomLocked ? Icons.lock : Icons.lock_open, _roomLocked ? 'افتح الغرفة' : 'قفل', _lockWithPin, on: _roomLocked),
            if (_host) _toolTile(Icons.mic, 'طلبات المايك', _toolsSheet),
          ]),
        );
      case 'dms':
        return _dmsLoading
            ? const Center(child: CircularProgressIndicator())
            : _dms.isEmpty
                ? const Center(child: Text('مفيش رسائل لسه', style: TextStyle(color: Colors.white54)))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    itemCount: _dms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final d = _dms[i];
                      return InkWell(
                        onTap: () {
                          setState(() => _panel = null);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => DmScreen(publicId: (d['pid'] as num).toInt(), name: '${d['name'] ?? ''}')));
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: gold.withOpacity(.25)),
                          ),
                          child: Row(children: [
                            GoldAvatar(url: d['avatar'] as String?, size: 34),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Text('${d['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('${d['text'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ]),
                            ),
                            if ((d['unread'] as int? ?? 0) > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: G.red, borderRadius: BorderRadius.circular(10)),
                                child: Text('${d['unread']}', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                          ]),
                        ),
                      );
                    },
                  );
      case 'chat':
        return Column(children: [
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: [for (final e in _events.reversed.take(30)) _eventLine(e)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _chat,
                  focusNode: _chatNode,
                  onSubmitted: (_) => _sendChat(),
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'اكتب رسالة...',
                    filled: true,
                    fillColor: Colors.black45,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    suffixIcon: IconButton(onPressed: _sendChat, icon: const Icon(Icons.send, color: gold, size: 18)),
                  ),
                ),
              ),
            ]),
          ),
        ]);
      case 'emoji':
        if (!_micOn) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: Text('الإيموجي المتحرك للي على المايك بس', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 13))));
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Wrap(spacing: 14, runSpacing: 14, alignment: WrapAlignment.center, children: [
            for (final e in _emojiList)
              InkWell(
                onTap: () async {
                  setState(() => _panel = null);
                  if (demo) {
                    _emojiFly(_myId, e);
                    return;
                  }
                  try {
                    await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': '§e:$e|$_myId'});
                  } catch (_) {}
                },
                child: Text(e, style: const TextStyle(fontSize: 30)),
              ),
          ]),
        );
      case 'mic':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            InkWell(
              onTap: _toggleMic,
              customBorder: const CircleBorder(),
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _micOn && !_muted ? G.metalGrad : null,
                  color: _micOn && !_muted ? null : const Color(0xFF2A2119),
                  border: Border.all(color: _micOn && !_muted ? const Color(0xFFFFF6D0) : Colors.white30, width: 2),
                  boxShadow: _micOn && !_muted ? [BoxShadow(color: gold.withOpacity(.55), blurRadius: 18)] : null,
                ),
                child: Icon(_micOn && !_muted ? Icons.mic : Icons.mic_off, size: 40, color: _micOn && !_muted ? const Color(0xFF241708) : Colors.white70),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _micOn ? (_muted ? 'المايك مقفول' : 'المايك شغال') : 'أنت مش على المايك',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _micOn && !_muted ? gold : Colors.white70),
            ),
            const SizedBox(height: 10),
            if (_micOn)
              OutlinedButton.icon(
                onPressed: () {
                  setState(() => _panel = null);
                  _leaveSeat();
                },
                icon: const Icon(Icons.logout, size: 16, color: Colors.redAccent),
                label: const Text('الطلوع من المايك', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent)),
              ),
          ]),
        );
      case 'speaker':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            InkWell(
              onTap: _toggleSpeaker,
              customBorder: const CircleBorder(),
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _speakerOn ? G.metalGrad : null,
                  color: _speakerOn ? null : const Color(0xFF2A2119),
                  border: Border.all(color: _speakerOn ? const Color(0xFFFFF6D0) : Colors.white30, width: 2),
                  boxShadow: _speakerOn ? [BoxShadow(color: gold.withOpacity(.55), blurRadius: 18)] : null,
                ),
                child: Icon(_speakerOn ? Icons.volume_up : Icons.volume_off, size: 40, color: _speakerOn ? const Color(0xFF241708) : Colors.white70),
              ),
            ),
            const SizedBox(height: 8),
            Text(_speakerOn ? 'صوت الغرفة شغال' : 'صوت الغرفة مكتوم', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _speakerOn ? gold : Colors.white70)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.volume_mute, size: 18, color: Colors.white54),
              Expanded(
                child: Slider(
                  value: _vol.clamp(0.0, 1.0),
                  activeColor: gold,
                  inactiveColor: Colors.white24,
                  onChanged: (v) => _applyVol(v),
                ),
              ),
              const Icon(Icons.volume_up, size: 18, color: Colors.white54),
            ]),
            Text('${(_vol * 100).round()}%', style: const TextStyle(fontSize: 12, color: Colors.white54)),
          ]),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _ctlBtn(IconData i, VoidCallback f, {bool on = false, Color? color}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : Colors.transparent),
          child: Icon(i, color: on ? Colors.black : (color ?? const Color(0xFFEDEDED)), size: 22),
        ),
      );

  Widget _ctlArt(String k, VoidCallback f, {bool on = false}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 37,
          height: 37,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? gold.withOpacity(.22) : Colors.transparent,
            border: Border.all(color: on ? gold : Colors.transparent, width: 1.2),
          ),
          child: artImage(kRoomArtA[k] ?? kRoomArtB[k]!, size: 30),
        ),
      );

  void _openDms() => Navigator.push(context, MaterialPageRoute(builder: (_) => const Scaffold(body: SafeArea(child: MessagesTab()))));

  Widget _stripRow() {
    final pct = _rkTarget <= 0 ? 0.0 : (_rkTotal / _rkTarget).clamp(0.0, 1.0);
    final showBanner = _roomBannerOn && _stripBanners.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
      child: Row(children: [
        if (showBanner) ...[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFD36B), width: 1.6),
              boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 10)],
              color: const Color(0xFF241708),
              image: _stripBanners[_stripIdx % _stripBanners.length].imageUrl != null && _stripBanners[_stripIdx % _stripBanners.length].imageUrl!.isNotEmpty
                  ? DecorationImage(image: NetworkImage(_stripBanners[_stripIdx % _stripBanners.length].imageUrl!), fit: BoxFit.cover)
                  : null,
            ),
            child: _stripBanners[_stripIdx % _stripBanners.length].imageUrl == null || _stripBanners[_stripIdx % _stripBanners.length].imageUrl!.isEmpty
                ? const Icon(Icons.star, color: Color(0xFFFFD36B), size: 20)
                : null,
          ),
          const SizedBox(width: 8),
        ],
        // gift: bright gold, stands alone at the edge of the bar
        InkWell(
          onTap: () => _togglePanel('gift'),
          customBorder: const CircleBorder(),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF9DE), Color(0xFFFFD24A), Color(0xFFC98F22), Color(0xFF8A5A10)]),
              border: Border.all(color: const Color(0xFFFFF6D0), width: 1.6),
              boxShadow: [
                BoxShadow(color: gold.withOpacity(.75), blurRadius: 18, spreadRadius: 1),
                BoxShadow(color: Colors.black.withOpacity(.55), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: artImage(kRoomArtA['gift']!, size: 44),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: const Color(0xFF120C06).withOpacity(.92),
              border: Border.all(color: gold.withOpacity(.38), width: 1.2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.55), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _ctlArt('grid', () => _togglePanel('tools'), on: _panel == 'tools'),
              _ctlArt('mail', () => _togglePanel('dms'), on: _panel == 'dms'),
              _ctlArt('chat', () => _togglePanel('chat'), on: _panel == 'chat'),
              _ctlArt('emoji', () => _togglePanel('emoji'), on: _panel == 'emoji'),
              _ctlArt('mic', () => _togglePanel('mic'), on: _panel == 'mic'),
              _ctlArt('spk', () => _togglePanel('speaker'), on: _panel == 'speaker'),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Column(mainAxisSize: MainAxisSize.min, children: [
          RocketMini(
            level: _rkLevel,
            pct: pct,
            onTap: () {
              if (!_rocketOn) {
                _msg('الصاروخ قريبًا 🚀');
                return;
              }
              Navigator.push(context, MaterialPageRoute(builder: (_) => RocketScreen(roomId: widget.roomId, roomName: widget.name)));
            },
          ),
          if (!_rocketOn)
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: G.vipGrad,
                boxShadow: G.glow(blur: 8, opacity: .5),
              ),
              child: const Text('قريبًا', style: TextStyle(fontFamily: 'Cairo', fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF4A2E00))),
            ),
        ]),
      ]),
    );
  }

  Widget _stripBtn({required IconData icon, required Color color, required VoidCallback onTap, bool filled = false}) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: filled ? const LinearGradient(colors: [Color(0xFFFFE9A8), Color(0xFFC98F22)]) : null,
          color: filled ? null : const Color(0xFF140E08).withOpacity(.85),
          border: Border.all(color: filled ? const Color(0xFFFFF3CE) : color.withOpacity(.8), width: 2),
          boxShadow: [BoxShadow(color: color.withOpacity(.45), blurRadius: 14)],
        ),
        child: Icon(icon, color: filled ? Colors.black : color, size: 26),
      ),
    );
  }

  Widget _seat(SeatInfo s) {
    final pr = _prof[s.id] ?? {};
    final lv = ((pr['vip_level'] ?? 0) as num).toInt();
    final charm = _charm[s.id] ?? 0;
    return GestureDetector(
      onTap: () => _seatMenu(s),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          ValueListenableBuilder<String>(
            valueListenable: myFrame,
            builder: (_, fid, __) {
              final pid = (pr['public_id'] as num?)?.toInt();
              if (wearsStarFrame(pid)) {
                return SizedBox(
                  height: 62,
                  child: OverflowBox(
                    maxWidth: 260,
                    maxHeight: 260,
                    child: StarFrameAvatar(
                      url: pr['avatar_url'] as String?,
                      size: s.speaking ? 38 : 36,
                      fallbackIcon: Icons.person,
                    ),
                  ),
                );
              }
              return GoldAvatar(
                url: pr['avatar_url'] as String?,
                size: s.speaking ? 56 : 52,
                fallbackIcon: Icons.person,
                frame: s.isMe ? frameAsset(fid) : '',
              );
            },
          ),
          if (_burst != null)
            SeatBurstFx(key: ValueKey('sb${_burst!['k']}'), emoji: '${_burst!['emoji']}', image: _burst!['image'] as String?),
          for (final f in _emojis)
            if ('${f['who']}' == s.id)
              Positioned(
                top: -6,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('em${f['k']}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 2300),
                    builder: (_, v, __) => Opacity(
                      opacity: v < .75 ? 1 : ((1 - v) * 4).clamp(0, 1).toDouble(),
                      child: Transform.translate(
                        offset: Offset(0, -10 * v),
                        child: Transform.scale(scale: 0.7 + 0.5 * (v < .25 ? v / .25 : 1), child: Text('${f['e']}', style: const TextStyle(fontSize: 34))),
                      ),
                    ),
                  ),
                ),
              ),
        ]),
        Text(s.isMe ? '${s.name} (أنت)' : s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
        if (s.speaking) const Padding(padding: EdgeInsets.only(top: 2), child: SpeakingBars()),
        RoleBadge(s.id, size: 9),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10), border: Border.all(color: gold.withOpacity(.4))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(charm >= 1000 ? '${(charm / 1000).toStringAsFixed(1)}K' : '$charm', style: const TextStyle(fontSize: 10, color: gold)),
            const SizedBox(width: 2),
            Icon(s.muted ? Icons.mic_off : Icons.favorite, size: 9, color: s.muted ? Colors.white54 : Colors.pinkAccent),
          ]),
        ),
      ]),
    );
  }

  Future<String?> _askPin(String title, {bool confirmSet = false}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title),
          content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.visiblePassword, maxLength: 12, decoration: InputDecoration(hintText: confirmSet ? 'باسورد (4 حروف أو أرقام على الأقل)' : 'الباسورد')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('تأكيد')),
          ],
        ),
      ),
    );
  }

  Future<void> _lockWithPin() async {
    if (_roomLocked) {
      if (demo) return setState(() => _roomLocked = false);
      _rpc('set_room_pin', {'p_room': widget.roomId, 'p_pin': ''}, 'الغرفة اتفتحت');
      return;
    }
    final pin = await _askPin('حط باسورد للغرفة', confirmSet: true);
    if (pin == null) return;
    if (pin.length < 4) {
      _msg('الباسورد لازم 4 على الأقل');
      return;
    }
    if (demo) return setState(() => _roomLocked = true);
    _rpc('set_room_pin', {'p_room': widget.roomId, 'p_pin': pin}, 'الغرفة اتقفلت بباسورد');
  }

  void _tool(String k, int v, String ok) {
    if (demo) {
      setState(() {
        if (k == 'theme') _theme = v;
        if (k == 'lock') _roomLocked = v == 1;
      });
      return;
    }
    _rpc('room_tool', {'p_room': widget.roomId, 'p_kind': k, 'p_val': v}, ok);
  }

  Widget _toolTile(IconData ic, String label, VoidCallback f, {bool on = false, bool toggle = false}) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 84,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 24,
              child: toggle
                  ? Transform.scale(
                      scale: .62,
                      child: Switch(value: on, onChanged: (_) => f(), activeThumbColor: gold, activeTrackColor: gold.withOpacity(.45), inactiveThumbColor: Colors.white70, inactiveTrackColor: Colors.white24),
                    )
                  : null,
            ),
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : const Color(0xFF4B4640)),
              child: Icon(ic, color: on ? Colors.black : Colors.white, size: 26),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white, height: 1.15)),
          ]),
        ),
      );

  bool _micReq = true;

  Future<void> _loadMicReq() async {
    if (demo) return;
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_settings', params: {'p_room': widget.roomId}) as Map);
      if (mounted) setState(() => _micReq = r['mic_request'] != false);
    } catch (_) {}
  }

  Future<void> _setMicReq(bool v) async {
    setState(() => _micReq = v);
    if (demo) return;
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_settings', params: {'p_room': widget.roomId}) as Map);
      await Supabase.instance.client.rpc('save_room_settings', params: {
        'p_room': widget.roomId,
        'p_name': r['name'] ?? '',
        'p_desc': r['desc'] ?? '',
        'p_seats': r['seats'] ?? 15,
        'p_theme': r['theme'] ?? 0,
        'p_mode': r['mode'] ?? 'open',
        'p_category': r['category'] ?? '',
        'p_mic_request': v,
      });
    } catch (_) {}
  }

  void _themePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF1C1814), borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 46, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 14),
                const Text('سمة الغرفة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 18),
                Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
                  for (var i = 0; i < _themes.length; i++)
                    GestureDetector(
                      onTap: () { Navigator.pop(ctx); _tool('theme', i, 'اتغيرت السمة'); },
                      child: Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _themes[i]),
                          border: Border.all(color: _theme == i ? gold : Colors.white24, width: _theme == i ? 3 : 1),
                        ),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void _toolsSheet() {
    if (_host) _loadMicReq();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          void both(VoidCallback f) {
            f();
            set(() {});
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF1C1814),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 46, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 14),
                    const Text('أدوات الغرفة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19)),
                    const SizedBox(height: 18),
                    Wrap(spacing: 2, runSpacing: 18, alignment: WrapAlignment.center, children: [
                      _toolTile(_speakerOn ? Icons.volume_up : Icons.volume_off, 'كتم الغرفة', () => both(_toggleSpeaker), on: !_speakerOn),
                      _toolTile(Icons.back_hand, 'تصفيق', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'clap'}, '👏'); }),
                      _toolTile(Icons.celebration, 'هتاف', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'cheer'}, '🎉'); }),
                      _toolTile(Icons.sentiment_very_satisfied, 'ضحك', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'laugh'}, '😂'); }),
                      _toolTile(Icons.palette, 'سمة الغرفة', () { Navigator.pop(ctx); _themePicker(); }),
                      _toolTile(_roomLocked ? Icons.lock : Icons.lock_open, _roomLocked ? 'افتح الغرفة' : 'قفل', () { Navigator.pop(ctx); _lockWithPin(); }, on: _roomLocked),
                      _toolTile(Icons.emoji_events, 'إخفاء جوائز الغرف الأخرى', () => both(() => hidePrizes = !hidePrizes), on: hidePrizes, toggle: true),
                      _toolTile(Icons.auto_awesome, 'تعطيل المؤثرات', () => both(() => setState(() => _fxOff = !_fxOff)), on: _fxOff, toggle: true),
                      if (_host) _toolTile(Icons.settings, 'إعدادات الغرفة', () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => RoomSettingsScreen(roomId: widget.roomId))); }),
                      if (_host) _toolTile(Icons.person_add_alt_1, 'طلب الميكروفون', () => both(() => _setMicReq(!_micReq)), on: _micReq, toggle: true),
                      if (_host) _toolTile(Icons.cleaning_services, 'مسح الدردشة', () { Navigator.pop(ctx); _tool('clear_chat', 0, 'اتمسحت الدردشة'); }),
                      if (_host) _toolTile(Icons.favorite_border, 'مسح الجاذبية', () { Navigator.pop(ctx); _tool('clear_charm', 0, 'اتصفّرت الجاذبية'); }),
                      _toolTile(Icons.emoji_events_outlined, 'داعمو الغرفة', () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => RankingPanel(kind: 'support', roomId: widget.roomId))); }),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slotW(int i) {
    final x = i < _slotInfo.length ? _slotInfo[i] : null;
    if (x != null) return _seat(x);
    return GestureDetector(onTap: () => _slotTap(i), child: _empty(i + 1, locked: _lockedSet.contains(i)));
  }

  Widget _empty(int n, {bool locked = false}) => Column(children: [
        SizedBox(
          width: 70, height: 70,
          child: Center(
            child: Container(
              width: 62, height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFF1E1E1E), Color(0xFF080808)]),
                border: Border.all(color: G.gold.withOpacity(.85), width: 1.6),
                boxShadow: G.glow(blur: 10, opacity: .35),
              ),
              child: Icon(locked ? Icons.lock : Icons.mic, color: G.goldBright, size: 28),
            ),
          ),
        ),
        Text(locked ? '$n' : 'فارغ', style: const TextStyle(fontFamily: 'Cairo', fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w600)),
      ]);
}

/// A gift icon that flies up from the bottom with sender and receiver.
class _GiftFlyer extends StatelessWidget {
  final Map e;
  const _GiftFlyer({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final emoji = giftEmoji('${p['icon']}');
    final qty = ((p['qty'] ?? 1) as num).toInt();
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 3000),
          builder: (_, t, __) {
            final y = 1 - Curves.easeOutCubic.transform((t * 1.4).clamp(0, 1));
            final op = t < .8 ? 1.0 : (1 - (t - .8) / .2);
            final sc = 0.6 + 1.6 * Curves.elasticOut.transform((t * 1.6).clamp(0, 1));
            return Opacity(
              opacity: op.clamp(0, 1),
              child: Align(
                alignment: Alignment(0, 0.9 - 1.4 * (1 - y)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Transform.scale(scale: sc, child: giftImg['${p['gift_id']}'] != null && p['icon'] == 'img' ? SizedBox(width: 110, height: 110, child: giftPicture(giftImg['${p['gift_id']}']!, 110)) : Text(emoji, style: const TextStyle(fontSize: 90, shadows: [Shadow(color: Colors.amber, blurRadius: 40)]))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(22), border: Border.all(color: gold)),
                    child: Text('${e['name']} ← ${p['to_name']}   ×$qty', style: const TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Lucky-gift marquee: slides across the top of the room when someone wins a
/// luck gift. ×multiplier on the left, «محظوظ» + winner name + coins in the
/// middle, avatar in a gold ring and a trophy on the right, crown on top.
class _LuckyMarquee extends StatefulWidget {
  final Map e;
  final Map prof;
  const _LuckyMarquee({super.key, required this.e, this.prof = const {}});
  @override
  State<_LuckyMarquee> createState() => _LuckyMarqueeState();
}

class _LuckyMarqueeState extends State<_LuckyMarquee> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 5200))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Map.from(widget.e['payload'] ?? {});
    final mult = ((p['mult'] ?? 0) as num).toInt();
    final payout = ((p['payout'] ?? 0) as num).toInt();
    final name = '${p['to_name'] ?? widget.e['name'] ?? ''}';
    final avatar = widget.prof['avatar_url'] as String?;
    final flag = '${p['flag'] ?? widget.prof['flag'] ?? ''}';
    return Positioned(
      top: 14,
      left: 6,
      right: 6,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final t = _c.value;
            double x = 0;
            double op = 1;
            if (t < .14) {
              x = 1.25 * (1 - t / .14);
              op = (t / .14).clamp(0.0, 1.0);
            } else if (t > .86 && !demo) {
              x = -1.25 * ((t - .86) / .14);
              op = (1 - (t - .86) / .14).clamp(0.0, 1.0);
            }
            return Opacity(
              opacity: op,
              child: Transform.translate(offset: Offset(x * 430, 0), child: _bar(mult, payout, name, avatar, flag)),
            );
          },
        ),
      ),
    );
  }

  Widget _bar(int mult, int payout, String name, String? avatar, String flag) {
    const deep = Color(0xFF4A2C05);
    const light = Color(0xFFFFF6D0);
    return SizedBox(
      height: 86,
      child: Stack(clipBehavior: Clip.none, children: [
        // wings on both ends
        Positioned(right: -6, top: 14, child: Transform.flip(flipX: false, child: const SizedBox(width: 54, height: 64, child: CustomPaint(painter: _WingPainter())))),
        Positioned(left: -6, top: 14, child: Transform.flip(flipX: true, child: const SizedBox(width: 54, height: 64, child: CustomPaint(painter: _WingPainter())))),
        // beveled gold bar
        Positioned(
          left: 26,
          right: 26,
          top: 12,
          child: Container(
            height: 62,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE9A8), Color(0xFFFFD976), Color(0xFFB57A12), Color(0xFF7A4A08)],
                stops: [0, .28, .72, 1],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF6B4710), width: 3),
              boxShadow: [BoxShadow(color: gold.withOpacity(.85), blurRadius: 24, spreadRadius: 2)],
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: light.withOpacity(.95), width: 1.4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                // right: avatar in a gold ring
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: light, width: 2.4),
                    boxShadow: [BoxShadow(color: gold.withOpacity(.9), blurRadius: 12)],
                    color: const Color(0xFF2A1B08),
                    image: avatar != null && avatar.isNotEmpty ? DecorationImage(image: NetworkImage(avatar), fit: BoxFit.cover) : null,
                  ),
                  alignment: Alignment.center,
                  child: avatar != null && avatar.isNotEmpty
                      ? null
                      : Text(name.isEmpty ? '?' : name.characters.first,
                          style: const TextStyle(color: Color(0xFFFFE9A8), fontWeight: FontWeight.bold, fontSize: 20)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('محظوظ',
                            style: const TextStyle(fontFamily: 'Cairo', color: deep, fontWeight: FontWeight.w900, fontSize: 15)),
                        if (flag.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Text(flag, style: const TextStyle(fontSize: 14)),
                        ],
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Cairo', color: deep, fontWeight: FontWeight.w900, fontSize: 15)),
                        ),
                      ]),
                      Text('حصل على ${fmtCoins(payout)} ذهب',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFF3A2200), fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // left: multiplier + trophy
                Text('×$mult',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      color: light,
                      shadows: [Shadow(color: Color(0xFF5A3405), blurRadius: 6, offset: Offset(1, 2))],
                    )),
                const SizedBox(width: 2),
                const Icon(Icons.emoji_events, color: Color(0xFF6B4710), size: 24),
              ]),
            ),
          ),
        ),
        // crown sitting on top of the bar
        Positioned(
          top: -2,
          left: 0,
          right: 0,
          child: Center(
            child: SizedBox(width: 46, height: 26, child: CustomPaint(painter: _CrownPainter())),
          ),
        ),
      ]),
    );
  }
}

/// Small gold crown for the lucky marquee.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final g = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF6D0), Color(0xFFFFD35B), Color(0xFF9A6A12)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFF6D0).withOpacity(.9);
    final crown = Path()
      ..moveTo(w * .08, h * .82)
      ..lineTo(w * .16, h * .22)
      ..lineTo(w * .33, h * .52)
      ..lineTo(w * .5, h * .1)
      ..lineTo(w * .67, h * .52)
      ..lineTo(w * .84, h * .22)
      ..lineTo(w * .92, h * .82)
      ..close();
    canvas.drawPath(crown, g);
    canvas.drawPath(crown, line);
    canvas.drawCircle(Offset(w * .5, h * .32), w * .045, Paint()..color = const Color(0xFFFFF6D0));
    canvas.drawCircle(Offset(w * .16, h * .3), w * .035, Paint()..color = const Color(0xFFFFF6D0));
    canvas.drawCircle(Offset(w * .84, h * .3), w * .035, Paint()..color = const Color(0xFFFFF6D0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Fan of gold feathers: one wing of the lucky marquee.
class _WingPainter extends CustomPainter {
  const _WingPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final base = Offset(w * .96, h * .5);
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [Color(0xFFFFF6D0), Color(0xFFFFC93C), Color(0xFF8A5A0C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = const Color(0xFFFFF6D0).withOpacity(.7);
    for (var i = 0; i < 5; i++) {
      final f = i / 4;
      final len = w * (0.98 - f * 0.42);
      final ang = -0.85 + f * 0.42; // fan from up to down
      final tip = base + Offset(-len * math.cos(ang), len * math.sin(ang));
      final ctrl = base + Offset(-len * .55 * math.cos(ang), len * .55 * math.sin(ang) - h * .06);
      final path = Path()
        ..moveTo(base.dx, base.dy - h * .07)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy - h * .09, tip.dx, tip.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy + h * .05, base.dx, base.dy + h * .07)
        ..close();
      canvas.drawPath(path, gold);
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Big gold banner that slides in from the top for large gifts and lucky wins.
class _GoldBanner extends StatelessWidget {
  final Map e;
  const _GoldBanner({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final payout = ((p['payout'] ?? 0) as num).toInt();
    final mult = ((p['mult'] ?? 0) as num).toInt();
    return Positioned(
      top: 40, left: 8, right: 8,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutBack,
          builder: (_, t, __) => Transform.translate(
            offset: Offset(0, -120 * (1 - t)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7A4A08), Color(0xFFFFD36B), Color(0xFF7A4A08)]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFF0B0), width: 2),
                boxShadow: [BoxShadow(color: gold.withOpacity(.7), blurRadius: 24)],
              ),
              child: Row(children: [
                Text(giftEmoji('${p['icon']}'), style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${e['name']} أهدى ${p['to_name']}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('${p['gift_name']} ×${p['qty']}${payout > 0 ? '   كسب ${fmtCoins(payout)} 🍀' : ''}', style: const TextStyle(color: Color(0xFF3A2200), fontSize: 13)),
                  ]),
                ),
                if (mult >= 10 && payout > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFFF0B0), width: 2)),
                    child: Text('🔥 ${mult}x', style: const TextStyle(color: Color(0xFFFFD36B), fontSize: 26, fontWeight: FontWeight.w900)),
                  )
                else if (mult > 1 && payout > 0)
                  Text('${mult}x', style: const TextStyle(color: Colors.black, fontSize: 30, fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

String rankName(int lv) => lv >= 7 ? 'ماسي' : lv >= 5 ? 'بلاتيني' : lv >= 3 ? 'ذهبي' : lv >= 1 ? 'فضي' : 'برونزي';
Color rankColor(int lv) => lv >= 7 ? const Color(0xFF6FE3FF) : lv >= 5 ? const Color(0xFFD7B6FF) : lv >= 3 ? const Color(0xFFFFD36B) : lv >= 1 ? const Color(0xFFCFD6DD) : const Color(0xFFD08A4E);
String entryEmoji(int lv) => const ['⭐', '🚗', '🏍️', '✈️', '🦅', '👹', '🚀', '🐉', '🦁'][lv.clamp(0, 8)];

/// ~2 second entrance: a vehicle or creature crosses the screen with the name and rank.
class _Entrance extends StatelessWidget {
  final Map e;
  const _Entrance({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final lv = ((p['vip'] ?? 0) as num).toInt();
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2400),
          builder: (_, t, __) {
            final x = -1.4 + 2.8 * Curves.easeInOut.transform(t);
            final op = t < .1 ? t * 10 : (t > .85 ? (1 - t) / .15 : 1.0);
            return Opacity(
              opacity: op.clamp(0, 1),
              child: Align(
                alignment: Alignment(x, -0.25),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(entryEmoji(lv), style: const TextStyle(fontSize: 78, shadows: [Shadow(color: Colors.amber, blurRadius: 30)])),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(18), border: Border.all(color: rankColor(lv))),
                    child: Text('${e['name']}  Lv$lv · ${rankName(lv)}', style: TextStyle(color: rankColor(lv), fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}


/// Our own lucky badge: small gold seal with "10". Pops up and spreads outward.
class LuckyBadge extends StatelessWidget {
  final double size;
  const LuckyBadge({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LuckyBadgePainter(), child: Center(child: Text('10', style: TextStyle(color: const Color(0xFFFFE08A), fontWeight: FontWeight.bold, fontSize: size * .3)))));
}

class _LuckyBadgePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final R = s.width / 2 * .95;
    final path = Path();
    for (var i = 0; i < 20; i++) {
      final rr = i.isEven ? R : R * .8;
      final a = math.pi * i / 10 - math.pi / 2;
      final pt = ctr + Offset(rr * math.cos(a), rr * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE08A), Color(0xFFC8891E)]).createShader(Offset.zero & s));
    c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = s.width * .03..color = const Color(0xFF5A3A0E)..strokeJoin = StrokeJoin.round);
    c.drawCircle(ctr, R * .58, Paint()..color = const Color(0xFF3A2812));
    c.drawCircle(ctr, R * .58, Paint()..style = PaintingStyle.stroke..strokeWidth = s.width * .025..color = const Color(0xFFFFF2C0));
import 'dart:async';

import 'package:flutter/material.dart';
import 'goldtheme.dart';
import 'customgift.dart';
import 'imagegift.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'banners.dart';
import 'rocket.dart';
import 'dlog.dart';
import 'dm.dart';
import 'social.dart';
import 'roomicons_a.dart';
import 'tabicons.dart';
import 'roomicons_b.dart';
import 'store.dart';
import 'music.dart';
import 'minimize.dart';
import 'marquee.dart' show hidePrizes;
import 'gifts.dart';
import 'badges.dart';
import 'luckyfx.dart';
import 'main.dart' show demo, demoGifts, gold, livekitUrl, buildTag;
import 'starframe.dart';
import 'vipframe.dart';
import 'roomsettings.dart';
import 'ranking.dart';
import 'games.dart';
import 'roomskin.dart';
import 'gamesheet.dart';
import 'userframe.dart';

String fmtCoins(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class SeatInfo {
  final String id, name;
  final bool speaking, muted, isMe;
  SeatInfo(this.id, this.name, {this.speaking = false, this.muted = false, this.isMe = false});
}

class RoomScreen extends StatefulWidget {
  final String roomId, name;
  final int seats;
  const RoomScreen({super.key, required this.roomId, required this.name, required this.seats});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  lk.Room? _room;
  String _status = 'بيتوصل...';
  bool _micOn = false; // sitting on a mic seat
  bool _muted = false;
  final RoomMusic _music = RoomMusic();
  final List<Map> _emojis = [];
  bool _speakerOn = true;
  bool _fxOff = false;
  bool _roomLocked = false;
  bool _lockedOut = false;
  bool _roomOwner = false;
  String? _roomCover;
  bool _canCover = false;
  bool _appOwner = false;
  Set<String> _ghosts = {};
  int _theme = 0;
  static const _themes = [
    [Color(0xFF0D1B3A), Color(0xFF3B2A5A), Color(0xFFB5603A), Color(0xFF2A150A)],
    [Color(0xFF0B2A1F), Color(0xFF14664A), Color(0xFFB8963A), Color(0xFF1A1208)],
    [Color(0xFF2A0B3A), Color(0xFF6A2BB5), Color(0xFFD06AA8), Color(0xFF1A0A20)],
    [Color(0xFF3A0B14), Color(0xFF8A1F2B), Color(0xFFE08A3D), Color(0xFF1F0A0A)],
    [Color(0xFF0A1A2A), Color(0xFF1F5A8A), Color(0xFF5ADBD0), Color(0xFF0A1218)],
    [Color(0xFF111111), Color(0xFF3A3A3A), Color(0xFF8A7A4A), Color(0xFF0A0A0A)],
  ];
  List<SeatInfo> _seats = [];
  List<SeatInfo?> _slotInfo = [];
  Set<int> _lockedSet = {};
  final Map<int, Map> _dbSeats = {};
  bool _dbLoaded = false;
  int _ownerPid = 0;
  int _listeners = 0;
  int _coins = 0;
  bool _host = false;
  bool _canMusic = false;
  Timer? _presence;
  bool _admin = false;
  String _myId = '';
  final _chat = TextEditingController();
  final _chatNode = FocusNode();
  List<String> _here = [];
  bool _following = false;
  String? _panel;
  double _vol = 1;
  List<Map> _dms = [];
  bool _dmsLoading = false;
  bool _followBusy = false;

  // live events
  final List<Map> _events = [];
  final Set<int> _seen = {};
  int _lastId = 0;
  Timer? _poll;
  RealtimeChannel? _ch;
  final Map<String, Map> _prof = {}; // public_id -> profile row
  final Map<String, int> _charm = {}; // public_id -> gift coins received
  final List<Map> _flyers = [];
  final List<int> _luckyBadges = [];
  final List<Map> _entries = [];
  final List<Map> _custom = [];
  Map? _banner;
  Map? _marquee;
  // --- luck gift flight, combo and win (see luckyfx.dart) ---
  Map? _launch; // the gift flying up from the bottom
  Map? _burst; // the copy landing on every occupied mic seat
  int _combo = 0;
  int _win = 0;
  int _multReached = 0;
  bool _congrats = false;
  String _lastLuckGift = '';
  String _lastLuckEmoji = '';
  String? _lastLuckImage;
  List<BannerItem> _stripBanners = [];
  bool _roomBannerOn = false;
  bool _rocketOn = false;
  int _stripIdx = 0;
  int _rkLevel = 1, _rkTotal = 0, _rkTarget = 500000;
  bool _rkLaunched = false, _rkPlayed = false, _rocketFx = false;
  Timer? _rkTimer, _stripTimer;
  final Map<int, bool> _seatMuted = {};
  int _fxKey = 0;

  @override
  void initState() {
    super.initState();
    loadGiftImages();
    _stripTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _stripBanners.length < 2) return;
      setState(() => _stripIdx = (_stripIdx + 1) % _stripBanners.length);
    });
    _rkTimer = Timer.periodic(const Duration(seconds: 15), (_) => _loadRocket());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStrip());
    final pn = Uri.base.queryParameters['panel'];
    if (pn != null && pn.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _togglePanel(pn); });
    Badges.load().then((_) { if (mounted) setState(() {}); });
    if (demo) {
      _loadDemo();
      if (demoGifts || Uri.base.queryParameters['gifts'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => _gifts());
      final inv = Uri.base.queryParameters['inv'];
      if (inv == 'slot') { _micOn = true; WidgetsBinding.instance.addPostFrameCallback((_) => _slotTap(11)); }
      if (inv == 'sheet') WidgetsBinding.instance.addPostFrameCallback((_) => _inviteSheet(2));
      if (Uri.base.queryParameters['gift'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => _gifts());
      if (inv == 'prompt') WidgetsBinding.instance.addPostFrameCallback((_) => _inviteReceived({'name': 'سهرة الشلة', 'payload': {'idx': 2}}));
      if (inv == 'tools') WidgetsBinding.instance.addPostFrameCallback((_) => _toolsSheet());
      if (inv == 'music') WidgetsBinding.instance.addPostFrameCallback((_) => hostMusicSheet(context, widget.roomId, Uri.base.queryParameters['music'] == '1', music: _music));
      if (const bool.fromEnvironment('DEMO_PIN')) WidgetsBinding.instance.addPostFrameCallback((_) => _askPin('الغرفة دي مقفولة. اكتب الباسورد'));
    } else {
      _connect();
    }
  }

  void _loadDemo() {
    _coins = 1000000;
    if (_ownerPid == 0) _ownerPid = 6200925;
    _status = '';
    _micOn = true;
    _listeners = 14;
    _canCover = true;
    _myId = '10002';
    _host = true;
    _seats = [
      SeatInfo('10002', 'محمد', speaking: true, isMe: true),
      SeatInfo('10015', 'أحمد', speaking: true),
      SeatInfo('10021', 'سارة', muted: true),
      SeatInfo('10034', 'كريم'),
      SeatInfo('10040', 'نور'),
      SeatInfo('10041', 'هدى'),
      SeatInfo('10042', 'يوسف'),
      SeatInfo('10043', 'ليلى'),
    ];
    for (var i = 0; i < _seats.length; i++) {
      _prof[_seats[i].id] = {'vip_level': i, 'display_name': _seats[i].name};
    }
    _slotInfo = [for (var i = 0; i < widget.seats; i++) i < _seats.length ? _seats[i] : null];
    _here = [for (final s in _seats) s.id, '10050', '10051', '10052', '10053'];
    if (widget.seats > 9) _lockedSet = {9};
    _charm['10015'] = 532;
    _charm['10021'] = 1200;
    _events.addAll([
      {'id': 1, 'kind': 'join', 'name': 'سارة', 'payload': {'vip': 3}},
      {'id': 2, 'kind': 'chat', 'name': 'أحمد', 'text': 'السلام عليكم يا شباب'},
      {'id': 3, 'kind': 'chat', 'name': 'كريم', 'text': 'منورين الروم 🌹'},
      {'id': 4, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_name': 'تاج النخبة', 'icon': 'crown', 'qty': 1, 'to_name': 'سارة', 'total': 20000, 'payout': 0, 'mult': 0, 'to_id': 10021}},
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Uri.base.queryParameters['fx'] == 'lucky') {
        _fx({'id': 98, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_id': 'ig_cola', 'gift_name': 'كولا V7', 'icon': 'img', 'qty': 1, 'to_name': 'أحمد', 'total': 50, 'payout': 250000, 'bonus': 10, 'mult': 250, 'to_id': 10015}});
        return;
      }
      _fx({'id': 99, 'kind': 'gift', 'name': 'أحمد', 'payload': {'gift_name': 'تاج النخبة', 'icon': 'crown', 'qty': 3, 'to_name': 'سارة', 'total': 60000, 'payout': 0, 'mult': 0, 'to_id': 10021}});
    });
  }

  Future<void> _connect() async {
    final c = Supabase.instance.client;
    try {
      await dlog('room: start $buildTag');
      try {
        await Permission.bluetoothConnect.request();
        await Permission.microphone.request();
      } catch (_) {}
      final res = await c.functions.invoke('livekit-token', body: {'room_id': widget.roomId, 'can_speak': true});
      await dlog('room: token ok');
      final data = res.data as Map;
      try {
        try {
          final w = await c.from('wallets').select().eq('user_id', c.auth.currentUser!.id).single();
          _coins = (w['balance'] as num).toInt();
        } catch (e) {
          dlog('wallet read: $e');
        }
        final p = await c.from('profiles').select('role,public_id').eq('id', c.auth.currentUser!.id).single();
        _admin = p['role'] == 'owner' || p['role'] == 'admin';
        _appOwner = p['role'] == 'owner';
        _myId = '${p['public_id']}';
        final r = await c.from('rooms').select('owner_id,locked,theme,cover_url').eq('id', widget.roomId).single();
        _host = _admin || r['owner_id'] == c.auth.currentUser!.id;
        try {
          _canMusic = _host || (await c.rpc('i_can_manage_music', params: {'p_room': widget.roomId})) == true;
        } catch (_) {
          _canMusic = _host;
        }
        _roomLocked = r['locked'] == true;
        _theme = ((r['theme'] ?? 0) as num).toInt().clamp(0, 5);
        _roomOwner = r['owner_id'] == c.auth.currentUser!.id;
        _roomCover = r['cover_url'] as String?;
        _canCover = _host;
        if (_roomLocked && !_roomOwner && !_appOwner) _lockedOut = true;
        try {
          final g = await c.rpc('get_ghosts') as List;
          _ghosts = {for (final x in g) '${x['public_id']}'};
        } catch (_) {}
        try {
          final op = await c.from('profiles').select('public_id').eq('id', r['owner_id']).single();
          _ownerPid = (op['public_id'] as num).toInt();
          _loadFollow();
        } catch (_) {}
      } catch (e) {
        dlog('identity load: $e');
      }
      if (_lockedOut) {
        if (mounted) setState(() => _status = 'الغرفة مقفولة');
        await Future.delayed(const Duration(milliseconds: 300));
        var ok = false;
        for (var t = 0; t < 3 && mounted && !ok; t++) {
          final pin = await _askPin(t == 0 ? 'الغرفة دي مقفولة. اكتب الباسورد' : 'الباسورد غلط، جرب تاني');
          if (pin == null) break;
          try {
            ok = (await c.rpc('check_room_pin', params: {'p_room': widget.roomId, 'p_pin': pin})) == true;
          } catch (_) {
            if (mounted) setState(() => _status = 'محاولات كتير. جرب بعد شوية.');
            return;
          }
        }
        if (!ok) {
          if (mounted) {
            setState(() => _status = 'مقدرناش ندخل الغرفة المقفولة');
            Navigator.pop(context);
          }
          return;
        }
        if (mounted) setState(() => _status = 'بيتوصل...');
      }
      await dlog('room: creating Room');
      final room = lk.Room();
      await dlog('room: Room created');
      room.addListener(_refresh);
      final l = room.createListener();
      l.on<lk.RoomDisconnectedEvent>((e) => dlog('room: disconnected ${e.reason}'));
      l.on<lk.RoomReconnectingEvent>((e) => dlog('room: reconnecting'));
      l.on<lk.RoomReconnectedEvent>((e) => dlog('room: reconnected'));
      l.on<lk.LocalTrackPublishedEvent>((e) => dlog('room: my track published ${e.publication.kind}'));
      l.on<lk.TrackSubscribedEvent>((e) => dlog('room: subscribed to ${e.participant.identity} ${e.track.kind}'));
      l.on<lk.ParticipantConnectedEvent>((e) => dlog('room: joined ${e.participant.identity}'));
      await dlog('room: connecting');
      await room.connect(livekitUrl, data['token'] as String).timeout(const Duration(seconds: 25));
      await dlog('room: connected');
      _room = room;
      try {
        await lk.Hardware.instance.setSpeakerphoneOn(true);
      } catch (e) {
        await dlog('speaker: $e');
      }
      await _loadSeats();
      _refresh();
      if (mounted) setState(() => _status = '');
      _startEvents();
      if (!_appOwner) {
        try {
          await c.rpc('post_join', params: {'p_room': widget.roomId});
        } catch (_) {}
        try {
          await c.rpc('notify_room_enter', params: {'p_room': widget.roomId});
        } catch (_) {}
      }
    } catch (e) {
      final t = e.toString();
      await dlog('room: connect error $t');
      final kicked = t.contains('kicked');
      if (mounted) {
        setState(() => _status = kicked
            ? 'اتطردت من الغرفة دي. جرب بعد شوية.'
            : 'مقدرناش نوصل. جرب تاني.\n${t.length > 140 ? t.substring(0, 140) : t}');
      }
    }
  }

  // ---- live events: realtime + a 3s poll as safety net
  void _ping() {
    if (demo) return;
    Supabase.instance.client.rpc('room_ping', params: {'p_room': widget.roomId}).then((_) {}, onError: (_) {});
  }

  Future<void> _startEvents() async {
    final c = Supabase.instance.client;
    _ping();
    _presence?.cancel();
    _presence = Timer.periodic(const Duration(seconds: 30), (_) => _ping());
    try {
      final old = await c.from('room_events').select().eq('room_id', widget.roomId).order('id', ascending: false).limit(40);
      for (final e in old.reversed) {
        _ingest(Map.from(e), animate: false);
        final ep = e['payload'];
        if (e['kind'] == 'tool' && ep is Map && '${ep['k']}' == 'clear_chat' && mounted) {
          setState(() => _events.removeWhere((x) => x['kind'] == 'chat'));
        }
      }
      for (final e in old) {
        if (e['kind'] == 'music') {
          _music.handle(Map.from(e), live: false, onChange: () { if (mounted) setState(() {}); });
          break;
        }
      }
    } catch (e) {
      dlog('events load: $e');
    }
    try {
      _ch = c
          .channel('room-${widget.roomId}')
          .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'room_events',
              filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
              callback: (p) => _ingest(Map.from(p.newRecord)))
          .subscribe();
    } catch (e) {
      dlog('realtime: $e');
    }
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final rows = await c.from('room_events').select().eq('room_id', widget.roomId).gt('id', _lastId).order('id').limit(50);
        for (final e in rows) {
          _ingest(Map.from(e));
        }
      } catch (_) {}
    });
  }

  void _ingest(Map e, {bool animate = true}) {
    final id = (e['id'] as num).toInt();
    if (_seen.contains(id)) return;
    _seen.add(id);
    if (id > _lastId) _lastId = id;
    if (!mounted) return;
    setState(() {
      _events.add(e);
      if (_events.length > 80) _events.removeAt(0);
      if (e['kind'] == 'gift') {
        final p = Map.from(e['payload'] ?? {});
        final k = '${p['to_id']}';
        _charm[k] = (_charm[k] ?? 0) + ((p['total'] ?? 0) as num).toInt();
      }
    });
    if (!animate) return;
    if (e['kind'] == 'chat' && '${e['text']}'.startsWith('§e:')) {
      final parts = '${e['text']}'.substring(3).split('|');
      _emojiFly(parts.length > 1 ? parts[1] : '', parts[0]);
    }
    if (e['kind'] == 'seats') _loadSeats();
    if (e['kind'] == 'tool') {
      final tp = Map.from(e['payload'] ?? {});
      final v = ((tp['v'] ?? 0) as num).toInt();
      setState(() {
        switch ('${tp['k']}') {
          case 'theme':
            _theme = v.clamp(0, 5);
            break;
          case 'lock':
            _roomLocked = v == 1;
            break;
          case 'clear_chat':
            _events.removeWhere((x) => x['kind'] == 'chat');
            break;
          case 'clear_charm':
            _charm.clear();
            break;
        }
      });
    }
    if (e['kind'] == 'effect') {
      final ef = '${(e['payload'] ?? {})['e']}';
      _msg('${e['name'] ?? ''} ${ef == 'clap' ? '👏' : ef == 'cheer' ? '🎉' : '😂'}');
    }
    if (e['kind'] == 'invite') {
      final ip = Map.from(e['payload'] ?? {});
      if ('${ip['to']}' == _myId && _myId.isNotEmpty) _inviteReceived(e);
    }
    if (e['kind'] == 'music') _music.handle(e, live: true, onChange: () { if (mounted) setState(() {}); });
    if (e['kind'] == 'gift') _fx(e);
    if (e['kind'] == 'join') _entry(e);
    if (e['kind'] == 'kick') {
      final p = Map.from(e['payload'] ?? {});
      if ('${p['target']}' == _myId && _myId.isNotEmpty) _kickedOut();
    }
  }

  void _kickedOut() {
    _room?.disconnect();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: const Directionality(textDirection: TextDirection.rtl, child: Text('اتطردت من الغرفة.')),
        actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('تمام'))],
      ),
    );
  }

  String get _comboName {
    for (final s in _seats) {
      if (s.isMe) return s.name;
    }
    return 'صاحبك';
  }

  /// The Combo button: resend the same luck gift to every occupied mic seat
  /// again, without opening the gift sheet.
  Future<void> _comboTap() async {
    if (_lastLuckGift.isEmpty) return;
    if (demo) {
      setState(() {
        _combo += 1;
        _win += 500;
      });
      return;
    }
    final targets = [for (final s in _seats) if (!s.isMe) s.id];
    if (targets.isEmpty) return;
    setState(() => _combo += 1);
    var gained = 0;
    for (final t in targets) {
      try {
        final r = await Supabase.instance.client.rpc('send_gift', params: {
          'p_receiver': int.parse(t),
          'p_gift': _lastLuckGift,
          'p_qty': 1,
          'p_room': widget.roomId,
        });
        final m = r as Map;
        gained += (m['lucky_payout'] as num).toInt();
        if (m['balance'] != null) _coins = (m['balance'] as num).toInt();
      } catch (_) {
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _win += gained;
      if (_combo >= 10) _congrats = true;
    });
    if (gained > 0) LuckySfx.coin();
    if (_congrats) {
      LuckySfx.win();
      Timer(const Duration(milliseconds: 4200), () {
        if (mounted) setState(() => _congrats = false);
      });
    }
  }

  void _entry(Map e) {
    final key = _fxKey++;
    setState(() => _entries.add({'k': key, 'e': e}));
    final hasFx = (Map.from(e['payload'] ?? {}))['fx'] != null;
    Timer(Duration(milliseconds: hasFx ? 4300 : 2600), () {
      if (mounted) setState(() => _entries.removeWhere((f) => f['k'] == key));
    });
  }

  void _fx(Map e) {
    if (_fxOff) return;
    final p = Map.from(e['payload'] ?? {});
    if (p['icon'] == 'img' && !giftImg.containsKey('${p['gift_id']}')) loadGiftImages().then((_) { if (mounted) setState(() {}); });
    if (p['icon'] == 'custom' && p['gift_id'] != null) {
      final ck = _fxKey++;
      setState(() => _custom.add({'k': ck, 'g': '${p['gift_id']}'}));
      Timer(const Duration(milliseconds: 11500), () {
        if (mounted) setState(() => _custom.removeWhere((f) => f['k'] == ck));
      });
    }
    if (((p['bonus'] ?? 0) as num) > 0 && _luckyBadges.length < 4) {
      final bk = _fxKey++;
      setState(() => _luckyBadges.add(bk));
      Timer(Duration(milliseconds: demo ? 600000 : 2400), () {
        if (mounted) setState(() => _luckyBadges.remove(bk));
      });
    }
    final key = _fxKey++;
    final lucky = ((p['payout'] ?? 0) as num) > 0 && ((p['mult'] ?? 0) as num) >= 2;
    final big = ((p['total'] ?? 0) as num) >= 5000 || ((p['payout'] ?? 0) as num) > 0;
    setState(() {
      _flyers.add({'k': key, 'e': e});
      if (lucky) {
        _marquee = {'k': key, 'e': e};
      } else if (big) {
        _banner = {'k': key, 'e': e};
      }
    });
    if (lucky) {
      final emoji = giftEmoji('${p['icon']}');
      final img = p['icon'] == 'img' ? giftImg['${p['gift_id']}'] : null;
      final mult = ((p['mult'] ?? 0) as num).toInt();
      _lastLuckGift = '${p['gift_id']}';
      _lastLuckEmoji = emoji;
      _lastLuckImage = img;
      LuckySfx.whoosh();
      setState(() {
        _launch = {'k': key, 'emoji': emoji, 'image': img};
        if (mult > _multReached) _multReached = mult;
      });
      Timer(const Duration(milliseconds: 850), () {
        if (!mounted) return;
        LuckySfx.coin();
        setState(() {
          _launch = null;
          _burst = {'k': key, 'emoji': emoji, 'image': img};
        });
      });
      Timer(const Duration(milliseconds: 2950), () {
        if (mounted && _burst != null && _burst!['k'] == key) setState(() => _burst = null);
      });
      Timer(Duration(milliseconds: demo ? 600000 : 5400), () {
        if (mounted && _marquee != null && _marquee!['k'] == key) setState(() => _marquee = null);
      });
    }
    Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _flyers.removeWhere((f) => f['k'] == key));
    });
    if (big) {
      Timer(const Duration(milliseconds: 4200), () {
        if (mounted && _banner != null && _banner!['k'] == key) setState(() => _banner = null);
      });
    }
  }

  void _refresh() {
    final room = _room;
    if (room == null || !mounted) return;
    final seatedIds = {for (final r in _dbSeats.values) '${r['public_id']}'};
    final all = <lk.Participant>[
      if (room.localParticipant != null) room.localParticipant!,
      for (final rp in room.remoteParticipants.values)
        if (!_ghosts.contains(rp.identity) || seatedIds.contains(rp.identity)) rp,
    ];
    lk.TrackPublication? micPub(lk.Participant p) => p.getTrackPublicationBySource(lk.TrackSource.microphone);
    final onMic = all.where((p) => micPub(p) != null).toList();
    final myPub = room.localParticipant == null ? null : micPub(room.localParticipant!);
    final byId = {for (final p in all) p.identity: p};
    final slotN = widget.seats;
    final slots = List<SeatInfo?>.filled(slotN, null);
    final locked = <int>{};
    var inDb = false;
    if (_dbLoaded) {
      _dbSeats.forEach((idx, row) {
        if (idx < 0 || idx >= slotN) return;
        if (row['locked'] == true) {
          locked.add(idx);
          return;
        }
        final id = '${row['public_id']}';
        final p = byId[id];
        final nm = (p != null && p.name.isNotEmpty) ? p.name : '${(_prof[id] ?? {})['display_name'] ?? id}';
        final mine = id == _myId;
        if (mine) inDb = true;
        slots[idx] = SeatInfo(id, nm, speaking: p?.isSpeaking ?? false, muted: p == null ? true : (micPub(p)?.muted ?? true), isMe: mine);
      });
      if (!inDb && myPub != null) {
        room.localParticipant?.setMicrophoneEnabled(false);
      }
    }
    setState(() {
      if (_dbLoaded) {
        _micOn = inDb;
        _muted = myPub == null ? true : (myPub.muted);
        _slotInfo = slots;
        _lockedSet = locked;
        _seats = [for (final x in slots) if (x != null) x];
        _listeners = all.length - _seats.length;
        _here = [for (final x in _seats) x.id, for (final p in all) if (!_seats.any((s) => s.id == p.identity)) p.identity];
      } else {
        _micOn = myPub != null;
        _muted = myPub?.muted ?? false;
        _seats = [
          for (final p in onMic.take(widget.seats))
            SeatInfo(p.identity, p.name.isEmpty ? p.identity : p.name,
                speaking: p.isSpeaking, muted: micPub(p)?.muted ?? false, isMe: p is lk.LocalParticipant)
        ];
        _listeners = all.length - _seats.length;
        _here = [for (final x in _seats) x.id, for (final p in all) if (!_seats.any((s) => s.id == p.identity)) p.identity];
      }
    });
    _loadProfiles([for (final p in all) p.identity, for (final x in _seats) x.id]);
  }

  Future<void> _loadStrip() async {
    await _loadRoomBannerFlag();
    final b = await loadBanners();
    if (!mounted) return;
    setState(() => _stripBanners = b.where((x) => x.active).toList());
    _loadRocket();
  }

  Future<void> _loadRocket() async {
    if (demo) {
      if (mounted) {
        setState(() {
          _rkTotal = 121761;
          _rkTarget = 500000;
          _rkLevel = 2;
        });
      }
      return;
    }
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_rocket_state', params: {'p_room': widget.roomId}) as Map);
      if (!mounted) return;
      final launched = r['launched'] == true;
      final justLaunched = launched && !_rkLaunched && !_rkPlayed;
      setState(() {
        _rkTotal = (r['total'] as num?)?.toInt() ?? 0;
        _rkTarget = (r['target'] as num?)?.toInt() ?? 500000;
        _rkLevel = (r['level'] as num?)?.toInt() ?? 1;
        _rkLaunched = launched;
      });
      if (justLaunched) {
        _rkPlayed = true;
        if (mounted) setState(() => _rocketFx = true);
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) setState(() => _rocketFx = false);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadSeats() async {
    if (demo) return;
    try {
      final rows = await Supabase.instance.client.from('room_seats').select('idx,public_id,locked,muted').eq('room_id', widget.roomId);
      _dbSeats
        ..clear()
        ..addAll({for (final r in rows) (r['idx'] as num).toInt(): Map.from(r)});
      _seatMuted.clear();
      for (final r in rows) {
        _seatMuted[(r['idx'] as num).toInt()] = r['muted'] == true;
      }
      _dbLoaded = true;
      _refresh();
    } catch (e) {
      dlog('seats: $e');
    }
  }

  Future<bool> _takeSeat(int idx) async {
    try {
      await Supabase.instance.client.rpc('take_seat', params: {'p_room': widget.roomId, 'p_idx': idx});
      await _loadSeats();
      return true;
    } catch (e) {
      final t = e.toString();
      if (t.contains('follow required')) {
        await _followDialog();
      } else if (t.contains('locked')) {
        _msg('المايك ده مقفول');
      } else if (t.contains('taken')) {
        _msg('المايك ده فيه حد');
      } else {
        _msg('مقدرناش نقعدك على المايك');
      }
      await _loadSeats();
      return false;
    }
  }

  Future<void> _loadFollow() async {
    if (demo || _ownerPid == 0) return;
    try {
      final r = await Supabase.instance.client.rpc('profile_card', params: {'p_public': _ownerPid});
      if (mounted && r != null) setState(() => _following = r['i_follow'] == true);
    } catch (_) {}
  }

  Future<void> _toggleFollow() async {
    if (_followBusy || _ownerPid == 0) return;
    final on = !_following;
    setState(() {
      _following = on;
      _followBusy = true;
    });
    if (!demo) {
      try {
        await Supabase.instance.client.rpc('follow_user', params: {'p_public': _ownerPid, 'p_on': on});
      } catch (_) {
        if (mounted) {
          setState(() => _following = !on);
          _msg('مقدرناش نتابع');
        }
      }
    }
    if (mounted) {
      setState(() => _followBusy = false);
      _msg(on ? 'تابعت الغرفة ✅' : 'لغيت المتابعة');
    }
  }

  Widget _followHeart() => InkWell(
        onTap: _toggleFollow,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: _following ? null : G.metalGrad,
            color: _following ? const Color(0xFF140E08) : null,
            border: Border.all(color: const Color(0xFFFFE9A8), width: 1.4),
            boxShadow: G.glow(blur: 12, opacity: _following ? .25 : .55),
          ),
          child: Icon(_following ? Icons.favorite : Icons.favorite_border,
              color: _following ? const Color(0xFFFFD700) : const Color(0xFF3A2400), size: 19),
        ),
      );

  Widget _hereStrip() {
    if (_here.isEmpty) return const SizedBox.shrink();
    final show = _here.take(9).toList();
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: EdgeInsets.zero,
        itemCount: show.length,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          final pr = _prof[show[i]] ?? const <String, dynamic>{};
          final url = pr['avatar_url'] as String?;
          return Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A1A),
              border: Border.all(color: G.gold.withOpacity(.85), width: 1.3),
              boxShadow: G.glow(blur: 6, opacity: .25),
            ),
            child: ClipOval(
              child: url != null && url.isNotEmpty
                  ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 17, color: G.goldBright))
                  : const Icon(Icons.person, size: 17, color: G.goldBright),
            ),
          );
        },
      ),
    );
  }

  Future<void> _followDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لازم تتابع الغرفة'),
          content: const Text('علشان تطلع على المايك لازم تتابع صاحب الغرفة الأول.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لاحقا')),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await Supabase.instance.client.rpc('follow_user', params: {'p_public': _ownerPid, 'p_on': true});
                  _msg('تابعت الغرفة ✅ اضغط على المايك تاني');
                } catch (_) {
                  _msg('مقدرناش نتابع');
                }
              },
              child: const Text('تابع'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sitAt(int idx) async {
    if (demo) {
      setState(() => _micOn = true);
      return;
    }
    final room = _room;
    if (room == null) {
      _msg('لسه بيتوصل. استنى ثانية.');
      return;
    }
    if (_micOn) {
      await _takeSeat(idx);
      return;
    }
    final st = await Permission.microphone.request();
    if (!st.isGranted) {
      _msg('لازم تسمح للمايك من إعدادات الموبايل');
      if (st.isPermanentlyDenied) await openAppSettings();
      return;
    }
    if (!await _takeSeat(idx)) return;
    try {
      await room.localParticipant?.setMicrophoneEnabled(!(_seatMuted[idx] == true));
    } catch (_) {}
    _refresh();
  }

  int? _firstFree() {
    for (var i = 0; i < widget.seats; i++) {
      if (_dbSeats[i] == null) return i;
    }
    return null;
  }

  void _slotTap(int i) {
    final s = i < _slotInfo.length ? _slotInfo[i] : null;
    if (s != null) {
      _seatMenu(s, idx: i);
      return;
    }
    final locked = _lockedSet.contains(i);
    final muted = _seatMuted[i] == true;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 44, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 4), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              child: Row(children: [
                const Icon(Icons.mic, color: gold, size: 20),
                const SizedBox(width: 8),
                Text('مايك ${i + 1}${locked ? ' (مقفول)' : ''}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
            ),
            if (_host && locked)
              _micRow(Icons.lock_open, 'فتح المايك', () {
                Navigator.pop(ctx);
                if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': i, 'p_locked': false}, 'اتفتح المايك');
              }),
            if (!locked || _host)
              _micRow(Icons.mic, _micOn ? 'انقل نفسك هنا' : 'الطلوع على المايك', () async {
                Navigator.pop(ctx);
                if (locked && _host && !demo) {
                  try {
                    await Supabase.instance.client.rpc('set_seat_lock', params: {'p_room': widget.roomId, 'p_idx': i, 'p_locked': false});
                  } catch (_) {}
                }
                _sitAt(i);
              }),
            if (_host)
              _micRow(Icons.person_add_alt_1, 'دعوة للمايك', () {
                Navigator.pop(ctx);
                _inviteSheet(i);
              }),
            if (_host && !locked)
              _micRow(Icons.lock, 'قفل المايك', () {
                Navigator.pop(ctx);
                if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': i, 'p_locked': true}, 'اتقفل المايك');
              }),
            if (!_host && locked)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Align(alignment: Alignment.centerRight, child: Text('المايك ده مقفول من صاحب الغرفة', style: TextStyle(color: Colors.white60))),
              ),
            _micRow(Icons.close, 'إلغاء', () => Navigator.pop(ctx)),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Widget _micRow(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white10))),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(.14), border: Border.all(color: gold.withOpacity(.6))),
            child: Icon(icon, color: gold, size: 18),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
        ]),
      ),
    );
  }

  Future<void> _toggleSeatMute(int i) async {
    final v = !(_seatMuted[i] == true);
    setState(() => _seatMuted[i] = v);
    if (demo) {
      _msg(v ? 'اتكتم المايك' : 'اتفتح الصوت');
      return;
    }
    try {
      await Supabase.instance.client.rpc('set_seat_mute', params: {'p_room': widget.roomId, 'p_idx': i, 'p_muted': v});
      _msg(v ? 'اتكتم المايك' : 'اتفتح الصوت');
    } catch (_) {
      _msg('مقدرناش نغير الكتم');
    }
  }

  void _inviteSheet(int idx) {
    final room = _room;
    final people = <MapEntry<String, String>>[];
    if (room != null) {
      for (final p in room.remoteParticipants.values) {
        if (_dbSeats.values.any((r) => '${r['public_id']}' == p.identity)) continue;
        people.add(MapEntry(p.identity, p.name.isEmpty ? p.identity : p.name));
      }
    }
    if (demo) people.addAll([const MapEntry('10015', 'أحمد'), const MapEntry('10021', 'سارة'), const MapEntry('10033', 'منى')]);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ListView(shrinkWrap: true, padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom), children: [
            ListTile(title: Text('ادعي حد لمايك ${idx + 1}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (people.isEmpty) const ListTile(title: Text('مفيش حد تاني في الغرفة', style: TextStyle(color: Colors.white60))),
            for (final x in people)
              ListTile(
                leading: const Icon(Icons.person, color: gold),
                title: Text(x.value),
                subtitle: Text('ID ${x.key}'),
                onTap: () {
                  Navigator.pop(ctx);
                  final pid = int.tryParse(x.key);
                  if (pid != null) _rpc('invite_to_seat', {'p_room': widget.roomId, 'p_idx': idx, 'p_public_id': pid}, 'الدعوة اتبعتت');
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'أو اكتب ID الصديق واضغط إرسال', isDense: true, border: OutlineInputBorder()),
                onSubmitted: (v) {
                  Navigator.pop(ctx);
                  final pid = int.tryParse(v.trim());
                  if (pid != null) _rpc('invite_to_seat', {'p_room': widget.roomId, 'p_idx': idx, 'p_public_id': pid}, 'الدعوة اتبعتت');
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _moveSheet(SeatInfo s) {
    int? from;
    _dbSeats.forEach((k, v) {
      if ('${v['public_id']}' == s.id) from = k;
    });
    final free = [for (var i = 0; i < widget.seats; i++) if (_dbSeats[i] == null || _dbSeats[i]!['public_id'] == null) i];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ListView(shrinkWrap: true, children: [
            ListTile(title: Text('انقل ${s.name} لمايك', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (free.isEmpty || from == null) const ListTile(title: Text('مفيش مايك فاضي', style: TextStyle(color: Colors.white60))),
            if (from != null)
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final i in free)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: ActionChip(
                      backgroundColor: gold,
                      label: Text('${i + 1}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        if (demo) return;
                        await _rpc('move_seat', {'p_room': widget.roomId, 'p_from': from, 'p_to': i}, 'اتنقل');
                        _loadSeats();
                      },
                    ),
                  ),
              ]),
          ]),
        ),
      ),
    );
  }

  void _inviteReceived(Map e) {
    final p = Map.from(e['payload'] ?? {});
    final idx = ((p['idx'] ?? 0) as num).toInt();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('دعوة للمايك 🎤'),
          content: Text('${e['name'] ?? 'صاحب الغرفة'} بيدعيك تطلع على المايك ${idx + 1}'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('رفض')),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _sitAt(idx);
              },
              child: const Text('قبول'),
            ),
          ],
        ),
      ),
    );
  }


  Future<void> _loadProfiles(List<String> ids) async {
    final need = [for (final i in ids) if (!_prof.containsKey(i) && int.tryParse(i) != null) int.parse(i)];
    if (need.isEmpty) return;
    for (final i in need) {
      _prof['$i'] = {};
    }
    try {
      final rows = await Supabase.instance.client.from('profiles').select('public_id,display_name,vip_level,avatar_url').inFilter('public_id', need);
      if (!mounted) return;
      setState(() {
        for (final r in rows) {
          _prof['${r['public_id']}'] = Map.from(r);
        }
      });
    } catch (_) {}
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
        if (_dbLoaded && _firstFree() == null) {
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
        if (_dbLoaded && !await _takeSeat(_firstFree() ?? 0)) return;
      }
      await dlog('mic: seated=$_micOn muted=$_muted');
      final lp = room.localParticipant;
      final pub = lp?.getTrackPublicationBySource(lk.TrackSource.microphone);
      if (pub == null) {
        await lp?.setMicrophoneEnabled(true);
      } else if (pub is lk.LocalTrackPublication) {
        if (pub.muted) {
          await pub.unmute();
        } else {
          await pub.mute();
        }
      }
      await dlog('mic: done');
      _refresh();
    } catch (e) {
      await dlog('mic: error $e');
      _msg('المايك فيه مشكلة: ${e.toString().length > 100 ? e.toString().substring(0, 100) : e}');
    }
  }

  Future<void> _leaveSeat() async {
    if (demo) {
      setState(() => _micOn = false);
      return;
    }
    try {
      await _room?.localParticipant?.setMicrophoneEnabled(false);
      await Supabase.instance.client.rpc('leave_seat', params: {'p_room': widget.roomId});
      await _loadSeats();
      _msg('نزلت من المايك');
    } catch (_) {}
  }

  static const _emojiList = ['😂', '😍', '🔥', '👏', '😎', '🥳', '😭', '🤣', '❤️', '🌹', '👍', '😮'];

  void _emojiPicker() {
    if (!_micOn) {
      _msg('الإيموجي المتحرك للي على المايك بس');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
            for (final e in _emojiList)
              InkWell(
                onTap: () async {
                  Navigator.pop(ctx);
                  if (demo) {
                    _emojiFly('${_myId.isEmpty ? '' : _myId}', e);
                    return;
                  }
                  try {
                    await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': '§e:$e|$_myId'});
                  } catch (_) {}
                },
                child: Text(e, style: const TextStyle(fontSize: 38)),
              ),
          ]),
        ),
      ),
    );
  }

  void _emojiFly(String who, String emo) {
    final key = _fxKey++;
    setState(() => _emojis.add({'k': key, 'who': who, 'e': emo}));
    Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _emojis.removeWhere((f) => f['k'] == key));
    });
  }

  Future<void> _toggleSpeaker() async {
    final v = !_speakerOn;
    try {
      if (!demo) await lk.Hardware.instance.setSpeakerphoneOn(v);
    } catch (_) {}
    setState(() => _speakerOn = v);
  }

  Future<void> _sendChat() async {
    final t = _chat.text.trim();
    if (t.isEmpty) return;
    _chat.clear();
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': t});
    } catch (e) {
      _msg(e.toString().contains('kicked') ? 'اتطردت من الغرفة' : 'مقدرناش نبعت الرسالة');
    }
  }

  void _msg(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  List<GiftTarget> _targets() {
    final mics = {for (final s in _seats) s.id};
    if (demo) {
      return [for (final s in _seats) if (!s.isMe) GiftTarget(s.id, s.name, onMic: true)];
    }
    return [
      for (final p in _room?.remoteParticipants.values ?? <lk.RemoteParticipant>[])
        GiftTarget(p.identity, p.name.isEmpty ? p.identity : p.name, onMic: mics.contains(p.identity)),
      if (_room?.localParticipant != null) GiftTarget(_room!.localParticipant!.identity, 'أنا', onMic: mics.contains(_room!.localParticipant!.identity), isMe: true),
    ];
  }

  void _gifts({List<GiftTarget>? only}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14110C),
      barrierColor: Colors.black54,
      useRootNavigator: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => GiftSheet(roomId: widget.roomId, coins: _coins, targets: only ?? _targets()),
    ).then((_) async {
      if (demo) return;
      try {
        final c = Supabase.instance.client;
        final w = await c.from('wallets').select().eq('user_id', c.auth.currentUser!.id).single();
        if (mounted) setState(() => _coins = (w['balance'] as num).toInt());
      } catch (_) {}
    });
  }

  Future<void> _rpc(String fn, Map<String, dynamic> p, String ok) async {
    try {
      await Supabase.instance.client.rpc(fn, params: p);
      _msg(ok);
    } catch (e) {
      dlog('rpc $fn: $e');
      _msg('مينفعش: ${e.toString().length > 80 ? e.toString().substring(0, 80) : e}');
    }
  }

  void _seatMenu(SeatInfo s, {int? idx}) {
    final nm = s.name;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text('$nm  (ID ${s.id})', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            if (!s.isMe || _admin)
              ListTile(
                leading: const Icon(Icons.card_giftcard, color: gold),
                title: const Text('ابعت هدية'),
                onTap: () {
                  Navigator.pop(ctx);
                  _gifts(only: [GiftTarget(s.id, nm)]);
                },
              ),
            if (s.isMe)
              ListTile(
                leading: Icon(_muted ? Icons.mic : Icons.mic_off, color: gold),
                title: Text(_muted ? 'افتح المايك' : 'اكتم المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleMic();
                },
              ),
            if (s.isMe)
              ListTile(
                leading: const Icon(Icons.arrow_downward, color: gold),
                title: const Text('انزل من المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _leaveSeat();
                },
              ),
            if (_host && idx != null)
              ListTile(
                leading: Icon((_seatMuted[idx] == true) ? Icons.volume_up : Icons.mic_off, color: gold),
                title: Text((_seatMuted[idx] == true) ? 'إلغاء كتم المايك' : 'كتم المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleSeatMute(idx);
                },
              ),
            if (_host && idx != null)
              ListTile(
                leading: const Icon(Icons.lock, color: gold),
                title: const Text('قفل المايك (بينزل اللي عليه)'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('set_seat_lock', {'p_room': widget.roomId, 'p_idx': idx, 'p_locked': true}, 'اتقفل المايك');
                },
              ),
            if (_host && !s.isMe)
              ListTile(
                leading: const Icon(Icons.swap_horiz, color: gold),
                title: const Text('انقله لمايك فاضي'),
                onTap: () {
                  Navigator.pop(ctx);
                  _moveSheet(s);
                },
              ),
            ListTile(
              leading: const Icon(Icons.person, color: gold),
              title: const Text('الملف الشخصي'),
              onTap: () {
                Navigator.pop(ctx);
                openProfile(context, int.tryParse(s.id) ?? 0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email, color: gold),
              title: const Text('منشن في الشات'),
              onTap: () {
                Navigator.pop(ctx);
                _chat.text = '${_chat.text}@$nm ';
                _chat.selection = TextSelection.collapsed(offset: _chat.text.length);
              },
            ),
            if (!s.isMe)
              ListTile(
                leading: const Icon(Icons.chat, color: gold),
                title: const Text('رسالة خاصة'),
                onTap: () {
                  Navigator.pop(ctx);
                  openDm(context, int.parse(s.id), nm);
                },
              ),
            if (_host && !s.isMe && idx != null)
              ListTile(
                leading: const Icon(Icons.mic_off, color: Colors.redAccent),
                title: const Text('نزّله من المايك'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('kick_seat', {'p_room': widget.roomId, 'p_idx': idx}, 'اتنزل');
                },
              ),
            if (_host && !s.isMe)
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                title: const Text('اطرده من الغرفة (ساعة)'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('kick_user', {'p_room': widget.roomId, 'p_public_id': int.parse(s.id), 'p_minutes': 60}, 'اتطرد');
                },
              ),
            if (_admin && !s.isMe)
              ListTile(
                leading: const Icon(Icons.block, color: Colors.redAccent),
                title: const Text('حظره من التطبيق'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('ban_user', {'p_public_id': int.parse(s.id), 'p_banned': true}, 'اتحظر');
                },
              ),
          ]),
        ),
      ),
    );
  }

  @override
  void dispose() {
    clearMinimized(widget.roomId);
    _presence?.cancel();
    if (!demo) Supabase.instance.client.rpc('room_leave', params: {'p_room': widget.roomId}).then((_) {}, onError: (_) {});
    _poll?.cancel();
    _rkTimer?.cancel();
    _stripTimer?.cancel();
    _music.dispose();
    _ch?.unsubscribe();
    _chat.dispose();
    _chatNode.dispose();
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

  Widget _circleBtn(IconData i, VoidCallback f, {bool on = false, Color? color}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46, height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : Colors.black45, border: Border.all(color: gold, width: 1.4)),
          child: Icon(i, color: on ? Colors.black : (color ?? gold), size: 24),
        ),
      );

  Widget _eventLine(Map e) {
    final k = e['kind'];
    final n = '${e['name'] ?? ''}';
    final p = Map.from(e['payload'] ?? {});
    Widget t;
    if (k == 'chat' && '${e['text']}'.startsWith('§e:')) {
      return const SizedBox.shrink();
    }
    if (k == 'chat') {
      final me = '${_prof[_myId]?['display_name'] ?? ''}';
      final mention = me.isNotEmpty && '${e['text']}'.contains('@$me');
      final bub = bubbleColors('${p['bubble'] ?? ''}');
      t = Text.rich(TextSpan(children: [WidgetSpan(alignment: PlaceholderAlignment.middle, child: RoleBadge(e['user_id'])), TextSpan(text: '$n: ', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)), TextSpan(text: '${e['text']}', style: mention ? const TextStyle(color: Color(0xFFFFE08A), fontWeight: FontWeight.bold) : null)]));
    } else if (k == 'join') {
      final lv = ((p['vip'] ?? 0) as num).toInt();
      t = Text.rich(TextSpan(children: [
        const TextSpan(text: 'مرحباً '),
        TextSpan(text: n, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
        TextSpan(text: '  Lv$lv · ${rankName(lv)}  ', style: TextStyle(color: rankColor(lv), fontSize: 11, fontWeight: FontWeight.bold)),
        const TextSpan(text: 'دخل الغرفة'),
      ]));
    } else if (k == 'gift') {
      t = Text.rich(TextSpan(children: [
        TextSpan(text: n, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
        TextSpan(text: ' أهدى ${p['to_name']} ${giftEmoji('${p['icon']}')} ${p['gift_name']} ×${p['qty']}'),
      ]));
    } else if (k == 'kick') {
      t = const Text('تم طرد عضو من الغرفة', style: TextStyle(color: Colors.redAccent));
    } else {
      return const SizedBox.shrink();
    }
    final canDel = k == 'chat' && !demo && ('${e['user_id']}' == '$_myId' || _admin || _host);
    final row = Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: k == 'chat' && bubbleColors('${p['bubble'] ?? ''}') != null ? null : Colors.black45,
            gradient: k == 'chat' && bubbleColors('${p['bubble'] ?? ''}') != null ? LinearGradient(colors: bubbleColors('${p['bubble'] ?? ''}')!) : null,
            borderRadius: BorderRadius.circular(14)),
        child: DefaultTextStyle(style: const TextStyle(fontSize: 13, color: Colors.white), child: t),
      ),
    );
    if (!canDel) return row;
    return GestureDetector(onLongPress: () => _deleteMsg(e), child: row);
  }

  Future<void> _deleteMsg(Map e) async {
    final id = e['id'];
    if (id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('مسح الرسالة'),
          content: const Text('الرسالة هتتشال عند كل اللي في الغرفة. متأكد؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('مسح')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.rpc('delete_room_message', params: {'p_event': id});
      if (mounted) setState(() => _events.removeWhere((x) => x['id'] == id));
    } catch (_) {
      if (mounted) _msg('مقدرناش نمسح الرسالة');
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final slots = widget.seats;
    Widget tile(int i) {
      final body = i < slots
          ? (_dbLoaded || demo ? _slotW(i) : (i < _seats.length ? _seat(_seats[i]) : _empty(i + 1)))
          : _empty(i + 1);
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text('No.$i',
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFE9A8))),
        body,
      ]);
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFF060504),
      body: Stack(children: [
        Positioned(top: -80, left: -60, child: Container(width: 260, height: 260, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [gold.withOpacity(.20), Colors.transparent])))),
        Positioned(bottom: 120, right: -80, child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0xFFFF8A3D).withOpacity(.20), Colors.transparent])))),
        SafeArea(
          child: Column(children: [
            if (_status.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                child: Text(_status, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ),
            Expanded(
              child: RoomSkin(
                title: widget.name,
                sub: 'ID: ${_ownerPid == 0 ? '—' : _ownerPid}',
                trophy: _coins,
                mics: [for (var i = 1; i <= 10; i++) tile(i)],
                panel: _panel == null ? null : _panelBody(),
                onPower: () => Navigator.pop(context),
                onBack: () => Navigator.pop(context),
                onSpeakerTop: () => _togglePanel('speaker'),
                onSearch: () => _inviteSheet(1),
                onBanner: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen())),
                onRocket: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RocketScreen(roomId: widget.roomId, roomName: widget.name))),
                onGame: () => openGamesSheet(context, roomId: widget.roomId, roomName: widget.name),
                onGift: _gifts,
                onTools: () => _togglePanel('tools'),
                onDms: _openDms,
                onEmoji: _emojiPicker,
                onSpeaker: () => _togglePanel('speaker'),
                chat: _chat,
                onSend: () => _sendChat(),
              ),
            ),
          ]),
        ),
        for (final f in _entries) (Map.from((f['e'] as Map)['payload'] ?? {}))['fx'] != null ? FxEntrance(key: ValueKey('e${f['k']}'), e: f['e'] as Map) : _Entrance(key: ValueKey('e${f['k']}'), e: f['e'] as Map),
        for (final f in _custom) CustomGiftFx(key: ValueKey('c${f['k']}'), giftId: f['g'] as String),
        for (final f in _flyers) _GiftFlyer(key: ValueKey(f['k']), e: f['e'] as Map),
        for (final b in _luckyBadges) LuckyBadgeSpread(key: ValueKey('lb$b')),
        if (_banner != null) _GoldBanner(key: ValueKey('b${_banner!['k']}'), e: _banner!['e'] as Map),
        if (_marquee != null)
          _LuckyMarquee(
            key: ValueKey('mq${_marquee!['k']}'),
            e: _marquee!['e'] as Map,
            prof: _prof['${((_marquee!['e'] as Map)['payload'] ?? {})['to_id']}'] ?? const {},
          ),
        if (_rocketFx) RocketFlight(level: _rkLevel, onDone: () => setState(() => _rocketFx = false)),
        if (_launch != null)
          GiftLaunchFx(key: ValueKey('lf${_launch!['k']}'), emoji: '${_launch!['emoji']}', image: _launch!['image'] as String?),
        Positioned(top: 6, left: 0, right: 0, child: Center(child: MultiplierShields(reached: _multReached))),
        if (_win > 0) Positioned(left: 10, top: 96, child: WinBar(amount: _win)),
        if (_combo > 0 && _lastLuckGift.isNotEmpty)
          Positioned(left: 12, bottom: 132, child: ComboButton(combo: _combo, onTap: _comboTap)),
        if (_congrats) Positioned(left: 0, right: 0, bottom: 214, child: CongratsBanner(name: _comboName, mult: _multReached < 10 ? 10 : _multReached)),
      ]),
    );
  }




  Widget _hostCard() {
    final x = _slotInfo.isNotEmpty ? _slotInfo[0] : null;
    final pr = x != null ? (_prof[x.id] ?? {}) : <String, dynamic>{};
    final url = pr['avatar_url'] as String?;
    return GestureDetector(
      onTap: () => x != null ? _seatMenu(x) : _slotTap(0),
      child: SizedBox(
        height: 98,
        child: Stack(alignment: Alignment.topCenter, children: [
          // gold arch
          Positioned(
            top: 4,
            left: 34,
            right: 34,
            bottom: -60,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(200)),
                border: Border(top: BorderSide(color: G.gold.withOpacity(.65), width: 1.6), left: BorderSide(color: G.gold.withOpacity(.35), width: 1.2), right: BorderSide(color: G.gold.withOpacity(.35), width: 1.2)),
              ),
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 2),
            GoldAvatar(url: url, size: 50, crown: true),
            const SizedBox(height: 1),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: G.vipGrad,
                  boxShadow: G.glow(blur: 8, opacity: .45),
                ),
                child: const Text('المضيف', style: TextStyle(fontFamily: 'Cairo', fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF4A2E00))),
              ),
              const SizedBox(width: 5),
              Text(x?.name ?? 'المضيف', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ]),
        ]),
      ),
    );
  }


  Future<void> _loadRoomBannerFlag() async {
    if (demo) return;
    try {
      final v = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_banner'});
      if (mounted) setState(() => _roomBannerOn = (v == '1' || v == 1 || v == true));
      try {
        final r = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_rocket'});
        if (mounted) setState(() => _rocketOn = (r == '1' || r == 1 || r == true));
      } catch (_) {}
    } catch (_) {
      if (mounted) setState(() => _roomBannerOn = false);
    }
  }

  Future<void> _setRoomCover() async {
    if (demo) {
      _msg('رفع غلاف الغرفة شغال في النسخة الحقيقية');
      return;
    }
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1000, maxHeight: 1000, imageQuality: 72);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      _msg('الصورة كبيرة (أكتر من ٢ ميجا). اختار صورة أصغر');
      return;
    }
    try {
      final c = Supabase.instance.client;
      final path = '${c.auth.currentUser!.id}/roomcover_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await c.storage.from('avatars').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      final url = c.storage.from('avatars').getPublicUrl(path);
      await c.from('rooms').update({'cover_url': url}).eq('id', widget.roomId);
      if (mounted) {
        setState(() => _roomCover = url);
        _msg('غلاف الغرفة اتغير ✅');
      }
    } catch (_) {
      if (mounted) _msg('مقدرناش نغير الغلاف (لازم تكون صاحب الغرفة)');
    }
  }

  Widget _roomBanner() => Container(
        height: 108,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: (_roomCover != null && _roomCover!.isNotEmpty)
              ? null
              : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF1B1550), G.purple, Color(0xFF05030F)]),
          image: (_roomCover != null && _roomCover!.isNotEmpty)
              ? DecorationImage(image: NetworkImage(_roomCover!), fit: BoxFit.cover)
              : null,
          border: Border.all(color: G.gold.withOpacity(.85), width: 1.6),
          boxShadow: G.glow(blur: 16, opacity: .45),
        ),
        child: Stack(children: [
          if (_roomCover != null && _roomCover!.isNotEmpty)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft,
                      colors: [Colors.black.withOpacity(.80), Colors.black.withOpacity(.28)]),
                ),
              ),
            ),
          if (_canCover)
            Positioned(
              left: 8,
              top: 8,
              child: InkWell(
                onTap: _setRoomCover,
                customBorder: const CircleBorder(),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black54, border: Border.all(color: G.gold.withOpacity(.9), width: 1.2)),
                  child: const Icon(Icons.photo_camera, size: 16, color: G.goldBright),
                ),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: RadialGradient(center: const Alignment(0, -.1), radius: .9, colors: [Colors.white.withOpacity(.18), Colors.transparent]),
              ),
            ),
          ),
          Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.mic, size: 40, color: G.goldBright,
                  shadows: [Shadow(color: G.gold, blurRadius: 18), Shadow(color: Colors.white.withOpacity(.8), blurRadius: 6)]),
            ]),
          ),
          Positioned(
            right: 14,
            top: 0,
            bottom: 0,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(widget.name, style: G.title(18)),
              const SizedBox(height: 2),
              const Text('أهلا بيكم في أتلو', style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: Color(0xFFD9D2FF))),
            ]),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: G.blueGrad,
                border: Border.all(color: G.gold.withOpacity(.9), width: 1.2),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.people, size: 13, color: G.goldBright),
                const SizedBox(width: 4),
                Text('$_listeners', style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ),
          ),
        ]),
      );

  void _togglePanel(String p) {
    setState(() => _panel = (_panel == p) ? null : p);
    if (p == 'dms' && _panel == 'dms') _loadDms();
  }

  Future<void> _loadDms() async {
    if (demo) {
      if (mounted) {
        setState(() {
          _dmsLoading = false;
          _dms = [
            {'pid': 10015, 'name': 'أحمد', 'text': 'أهلاً يا محمد', 'unread': 2},
            {'pid': 10021, 'name': 'سارة', 'text': 'تمام شكراً', 'unread': 0},
          ];
        });
      }
      return;
    }
    setState(() => _dmsLoading = true);
    try {
      final c = Supabase.instance.client;
      final me = c.auth.currentUser!.id;
      final rows = await c.from('dms').select().order('id', ascending: false).limit(200);
      final last = <String, Map>{};
      final unread = <String, int>{};
      for (final r in rows) {
        final peer = r['from_id'] == me ? r['to_id'] as String : r['from_id'] as String;
        last.putIfAbsent(peer, () => Map.from(r));
        if (r['to_id'] == me && r['read'] != true) unread[peer] = (unread[peer] ?? 0) + 1;
      }
      List<Map> out = [];
      if (last.isNotEmpty) {
        final ps = await c.from('profiles').select('id,public_id,display_name,avatar_url').inFilter('id', last.keys.toList());
        for (final p in ps) {
          out.add({
            'pid': p['public_id'],
            'name': p['display_name'],
            'avatar': p['avatar_url'],
            'text': last[p['id']]!['text'],
            'unread': unread[p['id']] ?? 0,
            'id': last[p['id']]!['id'],
          });
        }
        out.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
      }
      if (mounted) setState(() {
        _dms = out;
        _dmsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _dmsLoading = false);
    }
  }

  Future<void> _applyVol(double v) async {
    setState(() => _vol = v);
    final on = v > 0.01;
    if (on != _speakerOn) {
      setState(() => _speakerOn = on);
      if (!demo) {
        try { await lk.Hardware.instance.setSpeakerphoneOn(on); } catch (_) {}
      }
    }
  }

  Widget _panelBody() {
    const titles = {
      'gift': 'الهدايا',
      'tools': 'أدوات الغرفة',
      'dms': 'الرسائل',
      'chat': 'دردشة الغرفة',
      'emoji': 'الإيموجي',
      'mic': 'المايك',
      'speaker': 'الصوت',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1109).withOpacity(.97),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: gold.withOpacity(.55), width: 1.2),
        boxShadow: [BoxShadow(color: gold.withOpacity(.18), blurRadius: 18)],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 6, 0),
          child: Row(children: [
            Text(titles[_panel] ?? '', style: G.title(14)),
            const Spacer(),
            InkWell(
              onTap: () => setState(() => _panel = null),
              customBorder: const CircleBorder(),
              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 18, color: Color(0xFFFFE08A))),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(14), child: _panelContent())),
      ]),
    );
  }

  Widget _panelContent() {
    switch (_panel) {
      case 'gift':
        return GiftSheet(roomId: widget.roomId, coins: _coins, targets: _targets());
      case 'tools':
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
          child: Wrap(spacing: 2, runSpacing: 14, alignment: WrapAlignment.center, children: [
            _toolTile(_speakerOn ? Icons.volume_up : Icons.volume_off, 'كتم الغرفة', _toggleSpeaker, on: !_speakerOn),
            _toolTile(Icons.back_hand, 'تصفيق', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'clap'}, '👏') : null),
            _toolTile(Icons.celebration, 'هتاف', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'cheer'}, '🎉') : null),
            _toolTile(Icons.sentiment_very_satisfied, 'ضحك', () => !demo ? _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'laugh'}, '😂') : null),
            _toolTile(Icons.palette, 'سمة الغرفة', _themePicker),
            _toolTile(_roomLocked ? Icons.lock : Icons.lock_open, _roomLocked ? 'افتح الغرفة' : 'قفل', _lockWithPin, on: _roomLocked),
            if (_host) _toolTile(Icons.mic, 'طلبات المايك', _toolsSheet),
          ]),
        );
      case 'dms':
        return _dmsLoading
            ? const Center(child: CircularProgressIndicator())
            : _dms.isEmpty
                ? const Center(child: Text('مفيش رسائل لسه', style: TextStyle(color: Colors.white54)))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    itemCount: _dms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final d = _dms[i];
                      return InkWell(
                        onTap: () {
                          setState(() => _panel = null);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => DmScreen(publicId: (d['pid'] as num).toInt(), name: '${d['name'] ?? ''}')));
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: gold.withOpacity(.25)),
                          ),
                          child: Row(children: [
                            GoldAvatar(url: d['avatar'] as String?, size: 34),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Text('${d['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('${d['text'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                              ]),
                            ),
                            if ((d['unread'] as int? ?? 0) > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: G.red, borderRadius: BorderRadius.circular(10)),
                                child: Text('${d['unread']}', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                          ]),
                        ),
                      );
                    },
                  );
      case 'chat':
        return Column(children: [
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: [for (final e in _events.reversed.take(30)) _eventLine(e)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _chat,
                  focusNode: _chatNode,
                  onSubmitted: (_) => _sendChat(),
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'اكتب رسالة...',
                    filled: true,
                    fillColor: Colors.black45,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    suffixIcon: IconButton(onPressed: _sendChat, icon: const Icon(Icons.send, color: gold, size: 18)),
                  ),
                ),
              ),
            ]),
          ),
        ]);
      case 'emoji':
        if (!_micOn) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: Text('الإيموجي المتحرك للي على المايك بس', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 13))));
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Wrap(spacing: 14, runSpacing: 14, alignment: WrapAlignment.center, children: [
            for (final e in _emojiList)
              InkWell(
                onTap: () async {
                  setState(() => _panel = null);
                  if (demo) {
                    _emojiFly(_myId, e);
                    return;
                  }
                  try {
                    await Supabase.instance.client.rpc('send_chat', params: {'p_room': widget.roomId, 'p_text': '§e:$e|$_myId'});
                  } catch (_) {}
                },
                child: Text(e, style: const TextStyle(fontSize: 30)),
              ),
          ]),
        );
      case 'mic':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            InkWell(
              onTap: _toggleMic,
              customBorder: const CircleBorder(),
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _micOn && !_muted ? G.metalGrad : null,
                  color: _micOn && !_muted ? null : const Color(0xFF2A2119),
                  border: Border.all(color: _micOn && !_muted ? const Color(0xFFFFF6D0) : Colors.white30, width: 2),
                  boxShadow: _micOn && !_muted ? [BoxShadow(color: gold.withOpacity(.55), blurRadius: 18)] : null,
                ),
                child: Icon(_micOn && !_muted ? Icons.mic : Icons.mic_off, size: 40, color: _micOn && !_muted ? const Color(0xFF241708) : Colors.white70),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _micOn ? (_muted ? 'المايك مقفول' : 'المايك شغال') : 'أنت مش على المايك',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _micOn && !_muted ? gold : Colors.white70),
            ),
            const SizedBox(height: 10),
            if (_micOn)
              OutlinedButton.icon(
                onPressed: () {
                  setState(() => _panel = null);
                  _leaveSeat();
                },
                icon: const Icon(Icons.logout, size: 16, color: Colors.redAccent),
                label: const Text('الطلوع من المايك', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent)),
              ),
          ]),
        );
      case 'speaker':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            InkWell(
              onTap: _toggleSpeaker,
              customBorder: const CircleBorder(),
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _speakerOn ? G.metalGrad : null,
                  color: _speakerOn ? null : const Color(0xFF2A2119),
                  border: Border.all(color: _speakerOn ? const Color(0xFFFFF6D0) : Colors.white30, width: 2),
                  boxShadow: _speakerOn ? [BoxShadow(color: gold.withOpacity(.55), blurRadius: 18)] : null,
                ),
                child: Icon(_speakerOn ? Icons.volume_up : Icons.volume_off, size: 40, color: _speakerOn ? const Color(0xFF241708) : Colors.white70),
              ),
            ),
            const SizedBox(height: 8),
            Text(_speakerOn ? 'صوت الغرفة شغال' : 'صوت الغرفة مكتوم', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _speakerOn ? gold : Colors.white70)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.volume_mute, size: 18, color: Colors.white54),
              Expanded(
                child: Slider(
                  value: _vol.clamp(0.0, 1.0),
                  activeColor: gold,
                  inactiveColor: Colors.white24,
                  onChanged: (v) => _applyVol(v),
                ),
              ),
              const Icon(Icons.volume_up, size: 18, color: Colors.white54),
            ]),
            Text('${(_vol * 100).round()}%', style: const TextStyle(fontSize: 12, color: Colors.white54)),
          ]),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _ctlBtn(IconData i, VoidCallback f, {bool on = false, Color? color}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : Colors.transparent),
          child: Icon(i, color: on ? Colors.black : (color ?? const Color(0xFFEDEDED)), size: 22),
        ),
      );

  Widget _ctlArt(String k, VoidCallback f, {bool on = false}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Container(
          width: 37,
          height: 37,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? gold.withOpacity(.22) : Colors.transparent,
            border: Border.all(color: on ? gold : Colors.transparent, width: 1.2),
          ),
          child: artImage(kRoomArtA[k] ?? kRoomArtB[k]!, size: 30),
        ),
      );

  void _openDms() => Navigator.push(context, MaterialPageRoute(builder: (_) => const Scaffold(body: SafeArea(child: MessagesTab()))));

  Widget _stripRow() {
    final pct = _rkTarget <= 0 ? 0.0 : (_rkTotal / _rkTarget).clamp(0.0, 1.0);
    final showBanner = _roomBannerOn && _stripBanners.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
      child: Row(children: [
        if (showBanner) ...[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFFD36B), width: 1.6),
              boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 10)],
              color: const Color(0xFF241708),
              image: _stripBanners[_stripIdx % _stripBanners.length].imageUrl != null && _stripBanners[_stripIdx % _stripBanners.length].imageUrl!.isNotEmpty
                  ? DecorationImage(image: NetworkImage(_stripBanners[_stripIdx % _stripBanners.length].imageUrl!), fit: BoxFit.cover)
                  : null,
            ),
            child: _stripBanners[_stripIdx % _stripBanners.length].imageUrl == null || _stripBanners[_stripIdx % _stripBanners.length].imageUrl!.isEmpty
                ? const Icon(Icons.star, color: Color(0xFFFFD36B), size: 20)
                : null,
          ),
          const SizedBox(width: 8),
        ],
        // gift: bright gold, stands alone at the edge of the bar
        InkWell(
          onTap: () => _togglePanel('gift'),
          customBorder: const CircleBorder(),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF9DE), Color(0xFFFFD24A), Color(0xFFC98F22), Color(0xFF8A5A10)]),
              border: Border.all(color: const Color(0xFFFFF6D0), width: 1.6),
              boxShadow: [
                BoxShadow(color: gold.withOpacity(.75), blurRadius: 18, spreadRadius: 1),
                BoxShadow(color: Colors.black.withOpacity(.55), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: artImage(kRoomArtA['gift']!, size: 44),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: const Color(0xFF120C06).withOpacity(.92),
              border: Border.all(color: gold.withOpacity(.38), width: 1.2),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.55), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _ctlArt('grid', () => _togglePanel('tools'), on: _panel == 'tools'),
              _ctlArt('mail', () => _togglePanel('dms'), on: _panel == 'dms'),
              _ctlArt('chat', () => _togglePanel('chat'), on: _panel == 'chat'),
              _ctlArt('emoji', () => _togglePanel('emoji'), on: _panel == 'emoji'),
              _ctlArt('mic', () => _togglePanel('mic'), on: _panel == 'mic'),
              _ctlArt('spk', () => _togglePanel('speaker'), on: _panel == 'speaker'),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Column(mainAxisSize: MainAxisSize.min, children: [
          RocketMini(
            level: _rkLevel,
            pct: pct,
            onTap: () {
              if (!_rocketOn) {
                _msg('الصاروخ قريبًا 🚀');
                return;
              }
              Navigator.push(context, MaterialPageRoute(builder: (_) => RocketScreen(roomId: widget.roomId, roomName: widget.name)));
            },
          ),
          if (!_rocketOn)
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: G.vipGrad,
                boxShadow: G.glow(blur: 8, opacity: .5),
              ),
              child: const Text('قريبًا', style: TextStyle(fontFamily: 'Cairo', fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF4A2E00))),
            ),
        ]),
      ]),
    );
  }

  Widget _stripBtn({required IconData icon, required Color color, required VoidCallback onTap, bool filled = false}) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: filled ? const LinearGradient(colors: [Color(0xFFFFE9A8), Color(0xFFC98F22)]) : null,
          color: filled ? null : const Color(0xFF140E08).withOpacity(.85),
          border: Border.all(color: filled ? const Color(0xFFFFF3CE) : color.withOpacity(.8), width: 2),
          boxShadow: [BoxShadow(color: color.withOpacity(.45), blurRadius: 14)],
        ),
        child: Icon(icon, color: filled ? Colors.black : color, size: 26),
      ),
    );
  }

  Widget _seat(SeatInfo s) {
    final pr = _prof[s.id] ?? {};
    final lv = ((pr['vip_level'] ?? 0) as num).toInt();
    final charm = _charm[s.id] ?? 0;
    return GestureDetector(
      onTap: () => _seatMenu(s),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          ValueListenableBuilder<String>(
            valueListenable: myFrame,
            builder: (_, fid, __) {
              final pid = (pr['public_id'] as num?)?.toInt();
              if (wearsStarFrame(pid)) {
                return SizedBox(
                  height: 62,
                  child: OverflowBox(
                    maxWidth: 260,
                    maxHeight: 260,
                    child: StarFrameAvatar(
                      url: pr['avatar_url'] as String?,
                      size: s.speaking ? 38 : 36,
                      fallbackIcon: Icons.person,
                    ),
                  ),
                );
              }
              return GoldAvatar(
                url: pr['avatar_url'] as String?,
                size: s.speaking ? 56 : 52,
                fallbackIcon: Icons.person,
                frame: s.isMe ? frameAsset(fid) : '',
              );
            },
          ),
          if (_burst != null)
            SeatBurstFx(key: ValueKey('sb${_burst!['k']}'), emoji: '${_burst!['emoji']}', image: _burst!['image'] as String?),
          for (final f in _emojis)
            if ('${f['who']}' == s.id)
              Positioned(
                top: -6,
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('em${f['k']}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 2300),
                    builder: (_, v, __) => Opacity(
                      opacity: v < .75 ? 1 : ((1 - v) * 4).clamp(0, 1).toDouble(),
                      child: Transform.translate(
                        offset: Offset(0, -10 * v),
                        child: Transform.scale(scale: 0.7 + 0.5 * (v < .25 ? v / .25 : 1), child: Text('${f['e']}', style: const TextStyle(fontSize: 34))),
                      ),
                    ),
                  ),
                ),
              ),
        ]),
        Text(s.isMe ? '${s.name} (أنت)' : s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
        if (s.speaking) const Padding(padding: EdgeInsets.only(top: 2), child: SpeakingBars()),
        RoleBadge(s.id, size: 9),
        Container(
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10), border: Border.all(color: gold.withOpacity(.4))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(charm >= 1000 ? '${(charm / 1000).toStringAsFixed(1)}K' : '$charm', style: const TextStyle(fontSize: 10, color: gold)),
            const SizedBox(width: 2),
            Icon(s.muted ? Icons.mic_off : Icons.favorite, size: 9, color: s.muted ? Colors.white54 : Colors.pinkAccent),
          ]),
        ),
      ]),
    );
  }

  Future<String?> _askPin(String title, {bool confirmSet = false}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title),
          content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.visiblePassword, maxLength: 12, decoration: InputDecoration(hintText: confirmSet ? 'باسورد (4 حروف أو أرقام على الأقل)' : 'الباسورد')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('تأكيد')),
          ],
        ),
      ),
    );
  }

  Future<void> _lockWithPin() async {
    if (_roomLocked) {
      if (demo) return setState(() => _roomLocked = false);
      _rpc('set_room_pin', {'p_room': widget.roomId, 'p_pin': ''}, 'الغرفة اتفتحت');
      return;
    }
    final pin = await _askPin('حط باسورد للغرفة', confirmSet: true);
    if (pin == null) return;
    if (pin.length < 4) {
      _msg('الباسورد لازم 4 على الأقل');
      return;
    }
    if (demo) return setState(() => _roomLocked = true);
    _rpc('set_room_pin', {'p_room': widget.roomId, 'p_pin': pin}, 'الغرفة اتقفلت بباسورد');
  }

  void _tool(String k, int v, String ok) {
    if (demo) {
      setState(() {
        if (k == 'theme') _theme = v;
        if (k == 'lock') _roomLocked = v == 1;
      });
      return;
    }
    _rpc('room_tool', {'p_room': widget.roomId, 'p_kind': k, 'p_val': v}, ok);
  }

  Widget _toolTile(IconData ic, String label, VoidCallback f, {bool on = false, bool toggle = false}) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 84,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 24,
              child: toggle
                  ? Transform.scale(
                      scale: .62,
                      child: Switch(value: on, onChanged: (_) => f(), activeThumbColor: gold, activeTrackColor: gold.withOpacity(.45), inactiveThumbColor: Colors.white70, inactiveTrackColor: Colors.white24),
                    )
                  : null,
            ),
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(shape: BoxShape.circle, color: on ? gold : const Color(0xFF4B4640)),
              child: Icon(ic, color: on ? Colors.black : Colors.white, size: 26),
            ),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white, height: 1.15)),
          ]),
        ),
      );

  bool _micReq = true;

  Future<void> _loadMicReq() async {
    if (demo) return;
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_settings', params: {'p_room': widget.roomId}) as Map);
      if (mounted) setState(() => _micReq = r['mic_request'] != false);
    } catch (_) {}
  }

  Future<void> _setMicReq(bool v) async {
    setState(() => _micReq = v);
    if (demo) return;
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_settings', params: {'p_room': widget.roomId}) as Map);
      await Supabase.instance.client.rpc('save_room_settings', params: {
        'p_room': widget.roomId,
        'p_name': r['name'] ?? '',
        'p_desc': r['desc'] ?? '',
        'p_seats': r['seats'] ?? 15,
        'p_theme': r['theme'] ?? 0,
        'p_mode': r['mode'] ?? 'open',
        'p_category': r['category'] ?? '',
        'p_mic_request': v,
      });
    } catch (_) {}
  }

  void _themePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF1C1814), borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 46, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 14),
                const Text('سمة الغرفة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 18),
                Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
                  for (var i = 0; i < _themes.length; i++)
                    GestureDetector(
                      onTap: () { Navigator.pop(ctx); _tool('theme', i, 'اتغيرت السمة'); },
                      child: Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _themes[i]),
                          border: Border.all(color: _theme == i ? gold : Colors.white24, width: _theme == i ? 3 : 1),
                        ),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void _toolsSheet() {
    if (_host) _loadMicReq();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          void both(VoidCallback f) {
            f();
            set(() {});
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF1C1814),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 46, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 14),
                    const Text('أدوات الغرفة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19)),
                    const SizedBox(height: 18),
                    Wrap(spacing: 2, runSpacing: 18, alignment: WrapAlignment.center, children: [
                      _toolTile(_speakerOn ? Icons.volume_up : Icons.volume_off, 'كتم الغرفة', () => both(_toggleSpeaker), on: !_speakerOn),
                      _toolTile(Icons.back_hand, 'تصفيق', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'clap'}, '👏'); }),
                      _toolTile(Icons.celebration, 'هتاف', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'cheer'}, '🎉'); }),
                      _toolTile(Icons.sentiment_very_satisfied, 'ضحك', () { Navigator.pop(ctx); if (!demo) _rpc('room_effect', {'p_room': widget.roomId, 'p_kind': 'laugh'}, '😂'); }),
                      _toolTile(Icons.palette, 'سمة الغرفة', () { Navigator.pop(ctx); _themePicker(); }),
                      _toolTile(_roomLocked ? Icons.lock : Icons.lock_open, _roomLocked ? 'افتح الغرفة' : 'قفل', () { Navigator.pop(ctx); _lockWithPin(); }, on: _roomLocked),
                      _toolTile(Icons.emoji_events, 'إخفاء جوائز الغرف الأخرى', () => both(() => hidePrizes = !hidePrizes), on: hidePrizes, toggle: true),
                      _toolTile(Icons.auto_awesome, 'تعطيل المؤثرات', () => both(() => setState(() => _fxOff = !_fxOff)), on: _fxOff, toggle: true),
                      if (_host) _toolTile(Icons.settings, 'إعدادات الغرفة', () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => RoomSettingsScreen(roomId: widget.roomId))); }),
                      if (_host) _toolTile(Icons.person_add_alt_1, 'طلب الميكروفون', () => both(() => _setMicReq(!_micReq)), on: _micReq, toggle: true),
                      if (_host) _toolTile(Icons.cleaning_services, 'مسح الدردشة', () { Navigator.pop(ctx); _tool('clear_chat', 0, 'اتمسحت الدردشة'); }),
                      if (_host) _toolTile(Icons.favorite_border, 'مسح الجاذبية', () { Navigator.pop(ctx); _tool('clear_charm', 0, 'اتصفّرت الجاذبية'); }),
                      _toolTile(Icons.emoji_events_outlined, 'داعمو الغرفة', () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => RankingPanel(kind: 'support', roomId: widget.roomId))); }),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slotW(int i) {
    final x = i < _slotInfo.length ? _slotInfo[i] : null;
    if (x != null) return _seat(x);
    return GestureDetector(onTap: () => _slotTap(i), child: _empty(i + 1, locked: _lockedSet.contains(i)));
  }

  Widget _empty(int n, {bool locked = false}) => Column(children: [
        SizedBox(
          width: 70, height: 70,
          child: Center(
            child: Container(
              width: 62, height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFF1E1E1E), Color(0xFF080808)]),
                border: Border.all(color: G.gold.withOpacity(.85), width: 1.6),
                boxShadow: G.glow(blur: 10, opacity: .35),
              ),
              child: Icon(locked ? Icons.lock : Icons.mic, color: G.goldBright, size: 28),
            ),
          ),
        ),
        Text(locked ? '$n' : 'فارغ', style: const TextStyle(fontFamily: 'Cairo', fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w600)),
      ]);
}

/// A gift icon that flies up from the bottom with sender and receiver.
class _GiftFlyer extends StatelessWidget {
  final Map e;
  const _GiftFlyer({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final emoji = giftEmoji('${p['icon']}');
    final qty = ((p['qty'] ?? 1) as num).toInt();
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 3000),
          builder: (_, t, __) {
            final y = 1 - Curves.easeOutCubic.transform((t * 1.4).clamp(0, 1));
            final op = t < .8 ? 1.0 : (1 - (t - .8) / .2);
            final sc = 0.6 + 1.6 * Curves.elasticOut.transform((t * 1.6).clamp(0, 1));
            return Opacity(
              opacity: op.clamp(0, 1),
              child: Align(
                alignment: Alignment(0, 0.9 - 1.4 * (1 - y)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Transform.scale(scale: sc, child: giftImg['${p['gift_id']}'] != null && p['icon'] == 'img' ? SizedBox(width: 110, height: 110, child: giftPicture(giftImg['${p['gift_id']}']!, 110)) : Text(emoji, style: const TextStyle(fontSize: 90, shadows: [Shadow(color: Colors.amber, blurRadius: 40)]))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(22), border: Border.all(color: gold)),
                    child: Text('${e['name']} ← ${p['to_name']}   ×$qty', style: const TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Lucky-gift marquee: slides across the top of the room when someone wins a
/// luck gift. ×multiplier on the left, «محظوظ» + winner name + coins in the
/// middle, avatar in a gold ring and a trophy on the right, crown on top.
class _LuckyMarquee extends StatefulWidget {
  final Map e;
  final Map prof;
  const _LuckyMarquee({super.key, required this.e, this.prof = const {}});
  @override
  State<_LuckyMarquee> createState() => _LuckyMarqueeState();
}

class _LuckyMarqueeState extends State<_LuckyMarquee> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 5200))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Map.from(widget.e['payload'] ?? {});
    final mult = ((p['mult'] ?? 0) as num).toInt();
    final payout = ((p['payout'] ?? 0) as num).toInt();
    final name = '${p['to_name'] ?? widget.e['name'] ?? ''}';
    final avatar = widget.prof['avatar_url'] as String?;
    final flag = '${p['flag'] ?? widget.prof['flag'] ?? ''}';
    return Positioned(
      top: 14,
      left: 6,
      right: 6,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final t = _c.value;
            double x = 0;
            double op = 1;
            if (t < .14) {
              x = 1.25 * (1 - t / .14);
              op = (t / .14).clamp(0.0, 1.0);
            } else if (t > .86 && !demo) {
              x = -1.25 * ((t - .86) / .14);
              op = (1 - (t - .86) / .14).clamp(0.0, 1.0);
            }
            return Opacity(
              opacity: op,
              child: Transform.translate(offset: Offset(x * 430, 0), child: _bar(mult, payout, name, avatar, flag)),
            );
          },
        ),
      ),
    );
  }

  Widget _bar(int mult, int payout, String name, String? avatar, String flag) {
    const deep = Color(0xFF4A2C05);
    const light = Color(0xFFFFF6D0);
    return SizedBox(
      height: 86,
      child: Stack(clipBehavior: Clip.none, children: [
        // wings on both ends
        Positioned(right: -6, top: 14, child: Transform.flip(flipX: false, child: const SizedBox(width: 54, height: 64, child: CustomPaint(painter: _WingPainter())))),
        Positioned(left: -6, top: 14, child: Transform.flip(flipX: true, child: const SizedBox(width: 54, height: 64, child: CustomPaint(painter: _WingPainter())))),
        // beveled gold bar
        Positioned(
          left: 26,
          right: 26,
          top: 12,
          child: Container(
            height: 62,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE9A8), Color(0xFFFFD976), Color(0xFFB57A12), Color(0xFF7A4A08)],
                stops: [0, .28, .72, 1],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF6B4710), width: 3),
              boxShadow: [BoxShadow(color: gold.withOpacity(.85), blurRadius: 24, spreadRadius: 2)],
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: light.withOpacity(.95), width: 1.4),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                // right: avatar in a gold ring
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: light, width: 2.4),
                    boxShadow: [BoxShadow(color: gold.withOpacity(.9), blurRadius: 12)],
                    color: const Color(0xFF2A1B08),
                    image: avatar != null && avatar.isNotEmpty ? DecorationImage(image: NetworkImage(avatar), fit: BoxFit.cover) : null,
                  ),
                  alignment: Alignment.center,
                  child: avatar != null && avatar.isNotEmpty
                      ? null
                      : Text(name.isEmpty ? '?' : name.characters.first,
                          style: const TextStyle(color: Color(0xFFFFE9A8), fontWeight: FontWeight.bold, fontSize: 20)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('محظوظ',
                            style: const TextStyle(fontFamily: 'Cairo', color: deep, fontWeight: FontWeight.w900, fontSize: 15)),
                        if (flag.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Text(flag, style: const TextStyle(fontSize: 14)),
                        ],
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Cairo', color: deep, fontWeight: FontWeight.w900, fontSize: 15)),
                        ),
                      ]),
                      Text('حصل على ${fmtCoins(payout)} ذهب',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFF3A2200), fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // left: multiplier + trophy
                Text('×$mult',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      color: light,
                      shadows: [Shadow(color: Color(0xFF5A3405), blurRadius: 6, offset: Offset(1, 2))],
                    )),
                const SizedBox(width: 2),
                const Icon(Icons.emoji_events, color: Color(0xFF6B4710), size: 24),
              ]),
            ),
          ),
        ),
        // crown sitting on top of the bar
        Positioned(
          top: -2,
          left: 0,
          right: 0,
          child: Center(
            child: SizedBox(width: 46, height: 26, child: CustomPaint(painter: _CrownPainter())),
          ),
        ),
      ]),
    );
  }
}

/// Small gold crown for the lucky marquee.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final g = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF6D0), Color(0xFFFFD35B), Color(0xFF9A6A12)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFF6D0).withOpacity(.9);
    final crown = Path()
      ..moveTo(w * .08, h * .82)
      ..lineTo(w * .16, h * .22)
      ..lineTo(w * .33, h * .52)
      ..lineTo(w * .5, h * .1)
      ..lineTo(w * .67, h * .52)
      ..lineTo(w * .84, h * .22)
      ..lineTo(w * .92, h * .82)
      ..close();
    canvas.drawPath(crown, g);
    canvas.drawPath(crown, line);
    canvas.drawCircle(Offset(w * .5, h * .32), w * .045, Paint()..color = const Color(0xFFFFF6D0));
    canvas.drawCircle(Offset(w * .16, h * .3), w * .035, Paint()..color = const Color(0xFFFFF6D0));
    canvas.drawCircle(Offset(w * .84, h * .3), w * .035, Paint()..color = const Color(0xFFFFF6D0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Fan of gold feathers: one wing of the lucky marquee.
class _WingPainter extends CustomPainter {
  const _WingPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final base = Offset(w * .96, h * .5);
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [Color(0xFFFFF6D0), Color(0xFFFFC93C), Color(0xFF8A5A0C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = const Color(0xFFFFF6D0).withOpacity(.7);
    for (var i = 0; i < 5; i++) {
      final f = i / 4;
      final len = w * (0.98 - f * 0.42);
      final ang = -0.85 + f * 0.42; // fan from up to down
      final tip = base + Offset(-len * math.cos(ang), len * math.sin(ang));
      final ctrl = base + Offset(-len * .55 * math.cos(ang), len * .55 * math.sin(ang) - h * .06);
      final path = Path()
        ..moveTo(base.dx, base.dy - h * .07)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy - h * .09, tip.dx, tip.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy + h * .05, base.dx, base.dy + h * .07)
        ..close();
      canvas.drawPath(path, gold);
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Big gold banner that slides in from the top for large gifts and lucky wins.
class _GoldBanner extends StatelessWidget {
  final Map e;
  const _GoldBanner({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final payout = ((p['payout'] ?? 0) as num).toInt();
    final mult = ((p['mult'] ?? 0) as num).toInt();
    return Positioned(
      top: 40, left: 8, right: 8,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutBack,
          builder: (_, t, __) => Transform.translate(
            offset: Offset(0, -120 * (1 - t)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7A4A08), Color(0xFFFFD36B), Color(0xFF7A4A08)]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFF0B0), width: 2),
                boxShadow: [BoxShadow(color: gold.withOpacity(.7), blurRadius: 24)],
              ),
              child: Row(children: [
                Text(giftEmoji('${p['icon']}'), style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${e['name']} أهدى ${p['to_name']}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('${p['gift_name']} ×${p['qty']}${payout > 0 ? '   كسب ${fmtCoins(payout)} 🍀' : ''}', style: const TextStyle(color: Color(0xFF3A2200), fontSize: 13)),
                  ]),
                ),
                if (mult >= 10 && payout > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFFF0B0), width: 2)),
                    child: Text('🔥 ${mult}x', style: const TextStyle(color: Color(0xFFFFD36B), fontSize: 26, fontWeight: FontWeight.w900)),
                  )
                else if (mult > 1 && payout > 0)
                  Text('${mult}x', style: const TextStyle(color: Colors.black, fontSize: 30, fontWeight: FontWeight.w900)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

String rankName(int lv) => lv >= 7 ? 'ماسي' : lv >= 5 ? 'بلاتيني' : lv >= 3 ? 'ذهبي' : lv >= 1 ? 'فضي' : 'برونزي';
Color rankColor(int lv) => lv >= 7 ? const Color(0xFF6FE3FF) : lv >= 5 ? const Color(0xFFD7B6FF) : lv >= 3 ? const Color(0xFFFFD36B) : lv >= 1 ? const Color(0xFFCFD6DD) : const Color(0xFFD08A4E);
String entryEmoji(int lv) => const ['⭐', '🚗', '🏍️', '✈️', '🦅', '👹', '🚀', '🐉', '🦁'][lv.clamp(0, 8)];

/// ~2 second entrance: a vehicle or creature crosses the screen with the name and rank.
class _Entrance extends StatelessWidget {
  final Map e;
  const _Entrance({super.key, required this.e});
  @override
  Widget build(BuildContext context) {
    final p = Map.from(e['payload'] ?? {});
    final lv = ((p['vip'] ?? 0) as num).toInt();
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2400),
          builder: (_, t, __) {
            final x = -1.4 + 2.8 * Curves.easeInOut.transform(t);
            final op = t < .1 ? t * 10 : (t > .85 ? (1 - t) / .15 : 1.0);
            return Opacity(
              opacity: op.clamp(0, 1),
              child: Align(
                alignment: Alignment(x, -0.25),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(entryEmoji(lv), style: const TextStyle(fontSize: 78, shadows: [Shadow(color: Colors.amber, blurRadius: 30)])),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(18), border: Border.all(color: rankColor(lv))),
                    child: Text('${e['name']}  Lv$lv · ${rankName(lv)}', style: TextStyle(color: rankColor(lv), fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}


/// Our own lucky badge: small gold seal with "10". Pops up and spreads outward.
class LuckyBadge extends StatelessWidget {
  final double size;
  const LuckyBadge({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LuckyBadgePainter(), child: Center(child: Text('10', style: TextStyle(color: const Color(0xFFFFE08A), fontWeight: FontWeight.bold, fontSize: size * .3)))));
}

class _LuckyBadgePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final R = s.width / 2 * .95;
    final path = Path();
    for (var i = 0; i < 20; i++) {
      final rr = i.isEven ? R : R * .8;
      final a = math.pi * i / 10 - math.pi / 2;
      final pt = ctr + Offset(rr * math.cos(a), rr * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE08A), Color(0xFFC8891E)]).createShader(Offset.zero & s));
    c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = s.width * .03..color = const Color(0xFF5A3A0E)..strokeJoin = StrokeJoin.round);
    c.drawCircle(ctr, R * .58, Paint()..color = const Color(0xFF3A2812));
    c.drawCircle(ctr, R * .58, Paint()..style = PaintingStyle.stroke..strokeWidth = s.width * .025..color = const Color(0xFFFFF2C0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class LuckyBadgeSpread extends StatefulWidget {
  const LuckyBadgeSpread({super.key});
  @override
  State<LuckyBadgeSpread> createState() => _LuckyBadgeSpreadState();
}

class _LuckyBadgeSpreadState extends State<LuckyBadgeSpread> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200), value: demo ? .5 : 0);
  @override
  void initState() {
    super.initState();
    if (!demo) _c.forward();
  }
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sz = MediaQuery.of(context).size;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Curves.easeOut.transform(_c.value);
          final op = demo ? 1.0 : _c.value < .7 ? 1.0 : (1 - (_c.value - .7) / .3);
          return Stack(children: [
            for (var i = 0; i < 7; i++)
              Positioned(
                left: sz.width / 2 - 14 + math.cos(i * math.pi * 2 / 7 - math.pi / 2) * t * sz.width * .38,
                top: sz.height * .34 - 14 + math.sin(i * math.pi * 2 / 7 - math.pi / 2) * t * sz.height * .16,
                child: Opacity(opacity: op.clamp(0, 1), child: Transform.scale(scale: .6 + .5 * t, child: const LuckyBadge(size: 28))),
              ),
          ]);
        },
      ),
    );
  }
}
