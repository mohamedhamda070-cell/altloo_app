import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:ui' show PlatformDispatcher;

import 'admin.dart';
import 'completeprofile.dart';
import 'dlog.dart';
import 'games.dart';
import 'ludo.dart';
import 'rocket.dart';
import 'platformer.dart';
import 'customgift.dart';
import 'prettyid.dart';
import 'userbadges.dart';
import 'ranking.dart';
import 'dailycoins.dart';
import 'roomsettings.dart';
import 'announce.dart';
import 'dm.dart';
import 'social.dart';
import 'store.dart';
import 'package:image_picker/image_picker.dart';
import 'banners.dart';
import 'members.dart';
import 'marquee.dart';
import 'room.dart';
import 'minimize.dart';
import 'update.dart';
import 'promo.dart';
import 'wallet.dart';
import 'agents.dart';
import 'hosts.dart';

const supabaseUrl = 'https://xqnkufiguoksdvlrfjqr.supabase.co';
const supabaseKey = 'sb_publishable_QX_rqKTHoSZNtPXOB8GIjg_IdYG3EZH';
const bg = Color(0xFF150D07);
const card = Color(0xFF24170B);
const gold = Color(0xFFE8B84A);
const redBanner = Color(0xFF8A2222);
const livekitUrl = 'wss://altloo-carlax43.livekit.cloud';
const buildTag = 'b38';
const buildNum = int.fromEnvironment('BUILD_NUM', defaultValue: 0);
const demo = bool.fromEnvironment('DEMO');
const demoSignedIn = bool.fromEnvironment('DEMO_IN');
const demoRoom = bool.fromEnvironment('DEMO_ROOM');
const demoGifts = bool.fromEnvironment('DEMO_GIFTS');
const demoMembers = bool.fromEnvironment('DEMO_MEMBERS');
final demoPage = Uri.base.queryParameters['page'] ?? const String.fromEnvironment('DEMO_PAGE');
const demoAdmin = String.fromEnvironment('DEMO_ADMIN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!demo) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }
  FlutterError.onError = (d) => dlog('flutter error ${d.exceptionAsString()}');
  PlatformDispatcher.instance.onError = (e, st) {
    dlog('uncaught $e');
    return true;
  };
  dlog('app start $buildTag');
  runApp(const AltlooApp());
}

class AltlooApp extends StatelessWidget {
  const AltlooApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = const ColorScheme.dark(
      primary: gold,
      onPrimary: Colors.black,
      surface: bg,
      onSurface: Colors.white,
      secondaryContainer: gold,
      onSecondaryContainer: Colors.black,
    );
    return MaterialApp(
      navigatorKey: navKey,
      navigatorObservers: [MinObserver()],
      title: 'altloo Eg',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: gold,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: .3),
        ),
        cardColor: card,
        listTileTheme: ListTileThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: gold.withOpacity(.28))),
          iconColor: gold,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xEE24170B),
          indicatorColor: gold,
          height: 66,
          labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF24170B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: gold.withOpacity(.4))),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), textStyle: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF3A260C),
          contentTextStyle: const TextStyle(color: Color(0xFFFFE08A)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      builder: (context, child) => Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2410), Color(0xFF1C1109), Color(0xFF100A05)], stops: [0, .45, 1]),
          ),
        ),
        CustomPaint(painter: _PatternPainter()),
        ValueListenableBuilder<bool>(
          valueListenable: marqueeOn,
          builder: (ctx, on, c) {
            if (!on || c == null) return c ?? const SizedBox();
            final mq = MediaQuery.of(ctx);
            return MediaQuery(
              data: mq.copyWith(padding: mq.padding.copyWith(top: mq.padding.top + 62)),
              child: c,
            );
          },
          child: child ?? const SizedBox(),
        ),
        const MarqueeBar(),
      ]),
      home: const Gate(),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    if (demo && demoAdmin == 'users') return const UsersAdminScreen();
    if (demo && demoAdmin == 'rooms') return const RoomsAdminScreen();
    if (demo && demoMembers) return const MembersScreen();
    if (demo && demoPage == 'customgift') return const CustomGiftsScreen();
    if (demo && demoPage == 'pretty') return const PrettyIdsScreen();
    if (demo && demoPage == 'prettyadmin') return const PrettyAdminScreen();
    if (demo && demoPage == 'rank') return const RankingPanel(kind: 'wealth');
    if (demo && demoPage == 'roomsettings') return const RoomSettingsScreen(roomId: 'demo');
    if (demo && demoPage == 'dailycoins') return const DailyCoinsScreen();
    if (demo && demoPage == 'badges') return const BadgeDemoPage();
    if (demo && demoPage == 'inbox') return const Scaffold(body: SafeArea(child: MessagesTab()));
    if (demo && demoPage == 'announceadmin') return const AnnounceAdminScreen();
    if (demo && demoPage == 'vip') return const VipScreen();
    if (demo && demoPage == 'recharge') return const RechargeScreen();
    if (demo && demoPage == 'agents') return const AgentsScreen();
    if (demo && demoPage == 'hosts') return const HostAgencyScreen();
    if (demo && demoPage == 'profile') return const ProfileEditScreen();
    if (demo && demoPage == 'ludo') return const LudoScreen(demo: true);
    if (demo && demoPage == 'giftfx') return Stack(children: [const RoomScreen(roomId: 'x', name: 'سهرة الشلة', seats: 15), CustomGiftFx(giftId: 'demo', demoUrl: Uri.base.queryParameters['u'])]);
    if (demo && demoPage == 'games') return Scaffold(appBar: AppBar(title: const Text('ألعاب')), body: const GamesScreen());
    if (demo && demoPage == 'platformer') return const PlatformerGame();
    if (demo && demoPage == 'runner') return const RunnerGame();
    if (demo && demoPage == 'store') return Scaffold(appBar: AppBar(title: const Text('المتجر')), body: const StoreScreen());
    if (demo && demoPage == 'card') return const ProfileScreen(publicId: 10015);
    if (demo && demoPage == 'payments') return const PaymentsAdminScreen();
    if (demo && demoPage == 'daily') return Builder(builder: (c) { WidgetsBinding.instance.addPostFrameCallback((_) => showDaily(c)); return const Scaffold(); });
    if (demo && (demoRoom || demoPage == 'room')) return const RoomScreen(roomId: 'x', name: 'سهرة الشلة', seats: 15);
    if (demo && demoPage == 'login') return const SignInScreen();
    if (demo && demoPage == 'complete') return const CompleteProfileScreen();
    if (demo && demoPage == 'rocket') return const RocketScreen(roomId: 'x', roomName: 'سهرة الشلة');
    if (demo && demoPage == 'flight') return Stack(children: [const RoomScreen(roomId: 'x', name: 'سهرة الشلة', seats: 15), RocketFlight(level: 2)]);
    if (demo) return demoSignedIn ? const HomeScreen() : const SignInScreen();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snap) {
        final s = Supabase.instance.client.auth.currentSession;
        if (s == null && snap.hasError) {
          return const SignInScreen(error: 'الإيميل ده مش مسموح له يدخل. اطلب من صاحب التطبيق يضيفك.');
        }
        return s == null ? const SignInScreen() : const _ProfileGate();
      },
    );
  }
}

class SignInScreen extends StatefulWidget {
  final String? error;
  const SignInScreen({super.key, this.error});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool agreed = false;
  bool busy = false;

  Future<void> _google() async {
    if (!agreed || busy) return;
    setState(() => busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'altlooeg://login-callback',
      );
    } catch (_) {}
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.35),
            radius: 1.25,
            colors: [Color(0xFF4A3115), Color(0xFF241708), Color(0xFF0E0905)],
          ),
        ),
        child: SafeArea(
          child: Stack(children: [
            Positioned(
              top: 14,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.7))),
                child: const Text('18+', style: TextStyle(color: Color(0xFFFFD36B), fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
            Column(children: [
              const Spacer(flex: 2),
              Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xFFFFD36B), width: 2),
                  boxShadow: [BoxShadow(color: gold.withOpacity(.55), blurRadius: 40)],
                  color: Colors.black,
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/icon.png', fit: BoxFit.cover),
              ),
              const SizedBox(height: 26),
              const Text('ألتلو شات', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFFFFD36B))),
              const SizedBox(height: 8),
              const Text('عالم الغرف الصوتية والأصدقاء', style: TextStyle(color: Colors.white70, fontSize: 16)),
              const Spacer(flex: 3),
              if (widget.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(widget.error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 14)),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  height: 58,
                  child: FilledButton(
                    onPressed: agreed && !busy ? _google : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white24,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('متابعة باستخدام Google',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: agreed ? Colors.black : Colors.white70)),
                      const SizedBox(width: 12),
                      const SizedBox(width: 24, height: 24, child: CustomPaint(painter: _GoogleGPainter())),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  Checkbox(
                    value: agreed,
                    onChanged: (v) => setState(() => agreed = v == true),
                    activeColor: const Color(0xFFE8B84A),
                    checkColor: Colors.black,
                    side: BorderSide(color: gold.withOpacity(.9), width: 1.8),
                  ),
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      const TextSpan(text: 'أقر بأن عمري 18 عامًا فأكثر، وأوافق على ', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.6)),
                      TextSpan(text: 'شروط الخدمة', style: TextStyle(color: gold, fontSize: 13, decoration: TextDecoration.underline)),
                      const TextSpan(text: ' و', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      TextSpan(text: 'سياسة الخصوصية', style: TextStyle(color: gold, fontSize: 13, decoration: TextDecoration.underline)),
                      const TextSpan(text: ' و', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      TextSpan(text: 'إرشادات المجتمع', style: TextStyle(color: gold, fontSize: 13, decoration: TextDecoration.underline)),
                      const TextSpan(text: '.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    ])),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              const Text('التطبيق للبالغين 18 عامًا فأكثر فقط', style: TextStyle(color: Colors.white38, fontSize: 12)),
              const SizedBox(height: 26),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final rect = Rect.fromCircle(center: c, radius: r * .70);
    final w = r * .46;
    Paint arc(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    const red = Color(0xFFEA4335);
    const blue = Color(0xFF4285F4);
    const green = Color(0xFF34A853);
    const yellow = Color(0xFFFBBC05);
    canvas.drawArc(rect, 3.35, 1.35, false, arc(red));
    canvas.drawArc(rect, 4.95, 1.45, false, arc(blue));
    canvas.drawArc(rect, 1.05, 1.35, false, arc(green));
    canvas.drawArc(rect, 2.40, 1.05, false, arc(yellow));
    canvas.drawRect(Rect.fromLTWH(r, r - w / 2, r * .70, w), Paint()..color = blue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ProfileGate extends StatefulWidget {
  const _ProfileGate();
  @override
  State<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<_ProfileGate> {
  bool loading = true;
  bool complete = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final c = Supabase.instance.client;
      final p = await c.from('profiles').select('gender,birth_date').eq('id', c.auth.currentUser!.id).single();
      complete = p['gender'] != null && p['birth_date'] != null;
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: gold)));
    }
    if (!complete) {
      return CompleteProfileScreen(onDone: () {
        setState(() => loading = true);
        _check();
      });
    }
    return const HomeScreen();
  }
}

class RoomItem {
  final String id, name;
  final int seats;
  final String? cover;
  final int listeners;
  RoomItem(this.id, this.name, this.seats, {this.cover, this.listeners = 0});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int? publicId;
  int? coins;
  String name = '';
  String? avatar;
  bool isAdmin = demo;
  bool isOwner = false;
  List<RoomItem> rooms = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && Uri.base.queryParameters['nopromo'] != '1') showPromoPopup(context); });
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        publicId = 10002;
        coins = 1000000;
        name = 'محمد';
        rooms = [
          RoomItem('1', 'سهرة الشلة', 8),
          RoomItem('2', 'كورة وقهوة', 8),
          RoomItem('3', 'أغاني وطرب', 12),
        ];
        loading = false;
      });
      return;
    }
    final c = Supabase.instance.client;
    final uid = c.auth.currentUser!.id;
    final p = await c.from('profiles').select().eq('id', uid).single();
    final w = await c.from('wallets').select().eq('user_id', uid).single();
    List r;
    try {
      r = await c.rpc('rooms_trending');
    } catch (_) {
      r = await c.from('rooms').select('id,name,seats,cover_url').eq('active', true).order('created_at', ascending: false);
    }
    setState(() {
      publicId = p['public_id'] as int;
      name = p['display_name'] as String;
      avatar = p['avatar_url'] as String?;
      isAdmin = p['role'] == 'owner' || p['role'] == 'admin';
      isOwner = p['role'] == 'owner';
      coins = (w['balance'] as num).toInt();
      rooms = [for (final x in r) RoomItem(x['id'], x['name'], x['seats'], cover: x['cover_url'], listeners: ((x['listeners'] ?? 0) as num).toInt())];
      loading = false;
    });
    _stats();
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  Future<void> _create() async {
    final ctl = TextEditingController();
    int seats = 8;
    XFile? cover;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('غرفة جديدة'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'اسم الغرفة')),
            const SizedBox(height: 16),
            const Text('عدد المقاعد'),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final n in const [8, 12, 15, 20])
                ChoiceChip(label: Text('$n'), selected: seats == n, selectedColor: gold, labelStyle: TextStyle(color: seats == n ? Colors.black : Colors.white), onSelected: (_) => set(() => seats = n)),
            ]),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
                if (x != null) set(() => cover = x);
              },
              icon: const Icon(Icons.image, color: gold),
              label: Text(cover == null ? 'صورة الغرفة (اختياري)' : 'تم اختيار صورة ✅'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إنشاء')),
          ],
        ),
      ),
    );
    final n = ctl.text.trim();
    if (ok != true || n.isEmpty || demo) return;
    final c = Supabase.instance.client;
    try {
      final row = await c.from('rooms').insert({'owner_id': c.auth.currentUser!.id, 'name': n, 'seats': seats}).select('id').single();
      if (cover != null) {
        try {
          final path = '${c.auth.currentUser!.id}/room_${DateTime.now().millisecondsSinceEpoch}.jpg';
          await c.storage.from('avatars').uploadBinary(path, await cover!.readAsBytes(), fileOptions: const FileOptions(contentType: 'image/jpeg'));
          await c.from('rooms').update({'cover_url': c.storage.from('avatars').getPublicUrl(path)}).eq('id', row['id']);
        } catch (_) {}
      }
    } catch (e) {
      if (mounted) {
        final s = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.contains('one active room') ? 'عندك غرفة مفتوحة بالفعل. اقفلها الأول أو ادخلها.' : 'مقدرناش نفتح الغرفة')));
      }
    }
    _load();
  }

  int tab = demo ? (int.tryParse(Uri.base.queryParameters['tab'] ?? '') ?? 0) : 0;

  Widget _banner() => BannerCarousel(height: 130, showEmpty: isAdmin);

  Future<void> _setCover(RoomItem r) async {
    if (demo) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (x == null) return;
    try {
      final c = Supabase.instance.client;
      final path = '${c.auth.currentUser!.id}/room_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await c.storage.from('avatars').uploadBinary(path, await x.readAsBytes(), fileOptions: const FileOptions(contentType: 'image/jpeg'));
      await c.from('rooms').update({'cover_url': c.storage.from('avatars').getPublicUrl(path)}).eq('id', r.id);
      _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مقدرناش نغير صورة الغرفة (لازم تكون صاحب الغرفة)')));
    }
  }

  static const _frames = [
    [Color(0xFFFFE08A), Color(0xFFB8860B)],
    [Color(0xFFE8EEF5), Color(0xFF8A97A8)],
    [Color(0xFFE9A46A), Color(0xFF8B4A1E)],
  ];

  Widget _shield(String t, List<Color> cs, {double s = 26}) => Container(
        width: s,
        height: s * 1.15,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cs),
          borderRadius: BorderRadius.only(topLeft: const Radius.circular(6), topRight: const Radius.circular(6), bottomLeft: Radius.circular(s / 2), bottomRight: Radius.circular(s / 2)),
          border: Border.all(color: Colors.white70, width: 1.2),
        ),
        child: Text(t, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: s * .5)),
      );

  Widget _roomCard(RoomItem r, int i) {
    final top = i < 3;
    final fc = top ? _frames[i] : const [Color(0xFF6B4A12), Color(0xFF3A260C)];
    final icons = [Icons.star, Icons.nights_stay, Icons.music_note, Icons.wb_twilight];
    return InkWell(
      onLongPress: isAdmin ? () => _setCover(r) : null,
      onTap: () => openRoom(context, r.id, r.name, r.seats),
      child: Container(
        padding: EdgeInsets.all(top ? 3.5 : 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: fc),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFF0B0).withOpacity(top ? .9 : .5), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(fit: StackFit.expand, children: [
            if (r.cover != null && r.cover!.isNotEmpty)
              Image.network(r.cover!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: card))
            else
              Container(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFF5A3A12), card])),
                child: Center(child: Icon(icons[i % icons.length], color: gold.withOpacity(.85), size: 62)),
              ),
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 22, 10, 8),
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87])),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.mic, size: 14, color: gold),
                    Text(' ${r.seats}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    const SizedBox(width: 10),
                    const Icon(Icons.headphones, size: 14, color: gold),
                    Text(' ${r.listeners}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                  ]),
                ]),
              ),
            ),
            Positioned(top: 6, right: 8, child: _shield(top ? '${i + 1}' : '', top ? _frames[i] : _frames[2], s: top ? 30 : 22)),
            if (top) Positioned(top: 8, left: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)), child: Text('TOP ${i + 1}', style: const TextStyle(fontSize: 10, color: gold, fontWeight: FontWeight.bold)))),
          ]),
        ),
      ),
    );
  }

  int followers = 0, following = 0;
  Future<void> _stats() async {
    if (demo || publicId == null) return;
    try {
      final r = await Supabase.instance.client.rpc('profile_card', params: {'p_public': publicId});
      if (r != null && mounted) setState(() {
        followers = ((r['followers'] ?? 0) as num).toInt();
        following = ((r['following'] ?? 0) as num).toInt();
      });
    } catch (_) {}
  }

  Widget _pStat(String v, String l) => Expanded(
      child: Column(children: [
        Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(l, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ]));

  Widget _pTile(IconData ic, String t, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 58, height: 58,
            decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5A4020), Color(0xFF35240F)]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFB8902F))),
            child: Icon(ic, color: gold, size: 30),
          ),
          const SizedBox(height: 6),
          Text(t, style: const TextStyle(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );

  void _soonPage(String t) => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(t)), body: _soon(t))));

  Widget _vipCard(String t, IconData ic, VoidCallback f) => Expanded(
        child: InkWell(
          onTap: f,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 64,
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.6), width: 1.5)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(ic, color: gold),
              const SizedBox(width: 8),
              Text(t, style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
      );

  Widget _account() => ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 3), boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 14)]),
            child: CircleAvatar(radius: 38, backgroundColor: gold, backgroundImage: avatar != null && avatar!.isNotEmpty ? NetworkImage(avatar!) : null, child: avatar != null && avatar!.isNotEmpty ? null : const Icon(Icons.person, color: Colors.black, size: 40)),
          ),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => Clipboard.setData(ClipboardData(text: '$publicId')),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.copy, size: 14, color: Colors.white54),
                const SizedBox(width: 4),
                Text('ID $publicId', style: const TextStyle(color: Colors.white70)),
              ]),
            ),
          ]),
          const Spacer(),
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
            child: const Icon(Icons.edit, color: gold),
          ),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _pStat('$following', 'بيتابع'),
          _pStat('$followers', 'المتابعون'),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          _vipCard('نبيل', Icons.diamond_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()))),
          const SizedBox(width: 12),
          _vipCard('VIP', Icons.workspace_premium, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()))),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(22), border: Border.all(color: gold.withOpacity(.45), width: 1.5)),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.account_balance_wallet, color: gold),
              const SizedBox(width: 6),
              const Text('محفظتي', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              const Icon(Icons.monetization_on, color: gold, size: 20),
              const SizedBox(width: 4),
              Text(_fmt(coins ?? 0), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              childAspectRatio: .85,
              children: [
                _pTile(Icons.backpack_outlined, 'الحقيبة', () => _soonPage('الحقيبة')),
                _pTile(Icons.person_add_alt_1, 'دعوة صديق', () => _soonPage('دعوة صديق')),
                _pTile(Icons.business_center_outlined, 'الوكالة', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HostAgencyScreen()))),
                _pTile(Icons.storefront_outlined, 'المتجر', () => setState(() => tab = 1)),
                _pTile(Icons.star_border, 'المستوى', () => _soonPage('المستوى')),
                _pTile(Icons.add_card, 'شحن الرصيد', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen()))),
                _pTile(Icons.person_outline, 'ملفي', () => openProfile(context, publicId ?? 0)),
                _pTile(Icons.settings_outlined, 'الإعدادات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 12),
        ListTile(
          tileColor: card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: gold.withOpacity(.45))),
          leading: const Icon(Icons.diamond_outlined, color: gold),
          title: const Text('إعدادات VIP والنبلاء', style: TextStyle(color: gold)),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen())),
        ),
        const SizedBox(height: 8),
        ListTile(
            tileColor: card,
            leading: const Icon(Icons.edit, color: gold),
            title: const Text('تعديل الملف الشخصي'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
          ),
          const SizedBox(height: 8),
        ListTile(
          tileColor: card,
          leading: const Icon(Icons.event_available, color: gold),
          title: const Text('التسجيل اليومي'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => showDaily(context),
        ),
        const SizedBox(height: 8),
        if (isAdmin)
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.group_add, color: gold),
            title: const Text('الأعضاء المسموحين'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MembersScreen())),
          ),
        if (isAdmin) ...[
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.people, color: gold),
            title: const Text('إدارة المستخدمين'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersAdminScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.meeting_room, color: gold),
            title: const Text('إدارة الغرف'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomsAdminScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.receipt_long, color: gold),
            title: const Text('طلبات الشحن والاشتراك'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsAdminScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.movie_filter, color: gold),
            title: const Text('هدايا مخصصة (صور وفيديو)'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomGiftsScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.monetization_on, color: gold),
            title: const Text('الكوينز اليومية للمستخدمين'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyCoinsScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.campaign, color: gold),
            title: const Text('إرسال إشعار / إعلان للكل'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnounceAdminScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.tag, color: gold),
            title: const Text('الأرقام المميزة (إضافة وطلبات)'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrettyAdminScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.info_outline, color: gold),
            title: const Text('عن التطبيق'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: card,
            leading: const Icon(Icons.image, color: gold),
            title: const Text('البانرات'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BannersScreen())),
          ),
        ],
        const SizedBox(height: 8),
        ListTile(
          tileColor: card,
          leading: const Icon(Icons.logout, color: gold),
          title: const Text('تسجيل خروج'),
          onTap: demo ? null : () => Supabase.instance.client.auth.signOut(),
        ),
      ]);

  Widget _soon(String t) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.hourglass_empty, color: gold, size: 40),
        const SizedBox(height: 10),
        Text('$t قريباً', style: const TextStyle(color: Colors.white70, fontSize: 18)),
      ]));

  Widget _rooms() => RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _banner(),
          const RankingCards(),
          Row(children: [
            if (isOwner || demo) Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.5))),
              child: Row(children: [
                const Icon(Icons.monetization_on, color: gold, size: 18),
                const SizedBox(width: 4),
                Text(_fmt(coins ?? 0), style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              ]),
            ),
            const Spacer(),
            const Text('🔥 الرائج', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 12),
          if (rooms.isEmpty)
            const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('لسه مفيش غرف. افتح أول غرفة!', style: TextStyle(color: Colors.white54)))),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.8,
            children: [for (var i = 0; i < rooms.length; i++) _roomCard(rooms[i], i)],
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('altloo Eg', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (tab == 4) IconButton(icon: const Icon(Icons.settings, color: gold), tooltip: 'الإعدادات', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          const NotifBell(),
          const UpdateBell(),
        ],
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: _create,
              backgroundColor: gold,
              foregroundColor: Colors.black,
              icon: const Icon(Icons.mic),
              label: const Text('افتح غرفة'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xEE24170B),
        indicatorColor: gold,
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: Colors.black), label: 'الغرف'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront, color: Colors.black), label: 'المتجر'),
          NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports, color: Colors.black), label: 'ألعاب'),
          NavigationDestination(icon: MsgTabIcon(), selectedIcon: MsgTabIcon(selected: true), label: 'الرسائل'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: Colors.black), label: 'خاصتي'),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : [_rooms(), const StoreScreen(), const GamesScreen(), const MessagesTab(), _account()][tab],
    );
  }
}


/// Faint gold diamond lattice behind every screen.
class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE8B84A).withOpacity(.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const g = 46.0;
    for (double x = 0; x < size.width + g; x += g) {
      for (double y = 0; y < size.height + g; y += g) {
        final path = Path()
          ..moveTo(x, y - g / 2)
          ..lineTo(x + g / 2, y)
          ..lineTo(x, y + g / 2)
          ..lineTo(x - g / 2, y)
          ..close();
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
