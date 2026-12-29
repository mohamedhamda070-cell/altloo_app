import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData, FontLoader, NetworkAssetBundle;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:convert' show base64Decode;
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
import 'frame_top1.dart';
import 'frame_top2.dart';
import 'frame_top3.dart';
import 'dailycoins.dart';
import 'roomsettings.dart';
import 'announce.dart';
import 'dm.dart';
import 'social.dart';
import 'tabicons.dart';
import 'me.dart';
import 'topnav.dart';
import 'store.dart';
import 'package:image_picker/image_picker.dart';
import 'banners.dart';
import 'framesbox.dart';
import 'homecards.dart';
import 'unread.dart';
import 'userframe.dart';
import 'members.dart';
import 'marquee.dart';
import 'room.dart';
import 'minimize.dart';
import 'update.dart';
import 'promo.dart';
import 'wallet.dart';
import 'agents.dart';
import 'hosts.dart';
import 'goldtheme.dart';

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

Future<void> _loadCairo() async {
  try {
    const url = 'https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf';
    final bytes = await NetworkAssetBundle(Uri.parse(url)).load('');
    final loader = FontLoader('Cairo')..addFont(Future.value(bytes));
    await loader.load();
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadCairo();
  await loadMyFrame();
  if (demo && myFrame.value.isEmpty) myFrame.value = 'vip1';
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
        fontFamily: 'Cairo',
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
          indicatorColor: Colors.transparent,
          height: 66,
          labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
                fontSize: 12,
                fontWeight: st.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
                color: st.contains(WidgetState.selected) ? const Color(0xFFFFD700) : const Color(0xFF8C8C8C),
              )),
          iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
                color: st.contains(WidgetState.selected) ? const Color(0xFFFFD700) : const Color(0xFF8C8C8C),
              )),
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
        const SmokeBackground(child: SizedBox.expand()),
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
    if (demo && demoPage == 'events') return const EventsPage();
    if (demo && demoPage == 'announceadmin') return const AnnounceAdminScreen();
    if (demo && demoPage == 'banners') return const BannersScreen();
    if (demo && demoPage == 'frames') return const FramesBoxScreen();
    if (demo && demoPage == 'homecards') return const HomeCardsAdmin();
    if (demo && demoPage == 'homecardsview') {
      return const Scaffold(body: SafeArea(child: SingleChildScrollView(child: HomeCardsStrip())));
    }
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
      final p = await Map.from(await c.rpc('my_profile') as Map);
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

  final UnreadWatcher unread = UnreadWatcher();

  Widget _navItem(int i, String art, String label) {
    final sel = tab == i;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => tab = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(clipBehavior: Clip.none, children: [Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: sel
                    ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Color(0xFFFFF9DE), Color(0xFFFFD24A), Color(0xFFC98F22)])
                    : null,
                border: Border.all(color: sel ? const Color(0xFFFFF6D0) : Colors.transparent, width: 1.4),
                boxShadow: sel
                    ? [BoxShadow(color: gold.withOpacity(.6), blurRadius: 14, spreadRadius: 1)]
                    : null,
              ),
              child: Center(
                child: artImage(kTabArt[art]!, size: 30, color: sel ? null : const Color(0xFF8C8C8C)),
              ),
            ),
            if (art == 'chat')
              Positioned(
                left: 6,
                top: 6,
                child: ValueListenableBuilder<bool>(
                  valueListenable: unread,
                  builder: (_, on, __) => on
                      ? Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53935),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF0A0A0A), width: 1.5),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ]),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                  color: sel ? const Color(0xFFFFD700) : const Color(0xFF8C8C8C),
                )),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() => Container(
        height: 74,
        decoration: const BoxDecoration(
          color: Color(0xFF0A0A0A),
          border: Border(top: BorderSide(color: Color(0x33FFD700))),
        ),
        child: SafeArea(
          top: false,
          child: Row(children: [
            _navItem(0, 'room', 'الغرفة'),
            _navItem(1, 'chat', 'الدردشة'),
            _navItem(2, 'me', 'حسابي'),
          ]),
        ),
      );


  @override
  void dispose() {
    unread.dispose();
    super.dispose();
  }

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
    final p = await c.from('profiles').select('public_id,display_name,avatar_url,role').eq('id', uid).single();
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

  static const _topFrames = [kTop3, kTop2, kTop1]; // rank1=red, rank2=blue, rank3=gold

  Widget _topFrame(int i) => Image.memory(
        base64Decode(_topFrames[i]),
        fit: BoxFit.fill,
        gaplessPlayback: true,
      );

  Widget _roomCard(RoomItem r, int i) {
    final top = i < 3;
    final fc = top ? const [G.goldHi, G.goldBright, G.goldMid, G.bronze, G.goldBright] : const [G.bronzeLight, G.bronzeDark, G.bronze];
    final icons = [Icons.star, Icons.nights_stay, Icons.music_note, Icons.wb_twilight];
    return InkWell(
      onLongPress: isAdmin ? () => _setCover(r) : null,
      onTap: () => openRoom(context, r.id, r.name, r.seats),
      child: Container(
        padding: EdgeInsets.all(top ? 4.2 : 3.2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: G.metalGrad,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(.9), blurRadius: 22, offset: const Offset(0, 10)),
            BoxShadow(color: G.goldBright.withOpacity(top ? .34 : .20), blurRadius: 16, spreadRadius: 1),
          ],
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
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Colors.white.withOpacity(.14), Colors.transparent, Colors.black.withOpacity(.28)],
                        stops: const [0, .45, 1]),
                  ),
                ),
              ),
            ),
            if (!top) Positioned(top: 6, right: 8, child: _shield('', _frames[2], s: 22)),
            if (top) Positioned(left: -7, top: -7, right: -7, bottom: -7, child: IgnorePointer(child: _topFrame(i))),
          ]),
        ),
      ),
    );
  }

  int followers = 0, following = 0, visitors = 0;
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

  Widget _row(IconData ic, String t, VoidCallback f, {Color tint = G.gold}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GoldPanel(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          glowOn: false,
          onTap: f,
          child: Row(children: [
            Icon(ic, color: tint, size: 20, shadows: [Shadow(color: tint.withOpacity(.8), blurRadius: 8)]),
            const SizedBox(width: 10),
            Text(t, style: const TextStyle(fontFamily: 'Cairo', fontSize: 14.5, fontWeight: FontWeight.w700, color: G.goldHi)),
            const Spacer(),
            const Icon(Icons.chevron_left, color: G.gold, size: 20),
          ]),
        ),
      );

  Widget _roundIcon(IconData ic, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: G.panelGrad,
            border: Border.all(color: G.gold.withOpacity(.8), width: 1.4),
            boxShadow: G.glow(blur: 10, opacity: .35),
          ),
          child: Icon(ic, color: G.goldHi, size: 19),
        ),
      );

  Widget _account() => SmokeBackground(
        child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 26), children: [
          MeHeader(name: name, publicId: publicId ?? 0, avatar: avatar, coins: coins ?? 0),
          const SizedBox(height: 12),
          MeRooms(
            publicId: publicId ?? 0,
            onOpen: (id, nm, st) => openRoom(context, id, nm, st),
          ),
          const SizedBox(height: 14),
          Center(
            child: InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _morePage())),
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: Colors.white.withOpacity(.05),
                  border: Border.all(color: G.gold.withOpacity(.45), width: 1),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.more_horiz, color: G.goldBright, size: 18),
                  const SizedBox(width: 6),
                  Text('المزيد', style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w700, color: G.goldBright)),
                ]),
              ),
            ),
          ),
        ]),
      );

  Widget _morePage() => Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A0A0A),
          centerTitle: true,
          leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: G.gold, size: 18), onPressed: () => Navigator.pop(context)),
          title: const Text('المزيد', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, color: G.goldHi)),
        ),
        body: SmokeBackground(
          child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 26), children: [
          if (false) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _roundIcon(Icons.ios_share, () {
              Clipboard.setData(ClipboardData(text: '$publicId'));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الـ ID')));
            }),
            const Spacer(),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.male, color: Color(0xFF3B82F6), size: 18),
                const SizedBox(width: 4),
                Text(name.isEmpty ? '—' : name, style: G.title(21)),
              ]),
              const SizedBox(height: 2),
              Text('ID: $publicId', style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFD8D8D8))),
              const SizedBox(height: 7),
              const Row(mainAxisSize: MainAxisSize.min, children: [
                GoldPill(text: 'نبيل', icon: Icons.verified, tint: Color(0xFF0E9F5A)),
                SizedBox(width: 5),
                GoldPill(text: '18', icon: Icons.star, tint: Color(0xFF1B3AC9)),
                SizedBox(width: 5),
                GoldPill(text: '23', icon: Icons.star, tint: Color(0xFF1B3AC9)),
              ]),
            ]),
            const SizedBox(width: 10),
            Stack(clipBehavior: Clip.none, children: [
              GoldAvatar(url: avatar, size: 78, crown: true),
              Positioned(
                left: -4,
                bottom: -2,
                child: _roundIcon(Icons.edit, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen()))),
              ),
            ]),
          ]),
          const SizedBox(height: 16),
          GoldPanel(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen())),
            child: Row(children: [
              const Icon(Icons.chevron_left, color: G.gold, size: 20),
              const Spacer(),
              Text(_fmt(coins ?? 0), style: const TextStyle(fontFamily: 'Cairo', fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(width: 10),
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: G.vipGrad),
                child: const Icon(Icons.star, color: Color(0xFF6B4300), size: 22),
              ),
              const SizedBox(width: 12),
              Text('المحفظة', style: G.title(18)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: FeatureCard(
                title: 'VIP',
                icon: Icons.diamond,
                goldCard: true,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FeatureCard(
                title: 'الوكالة',
                icon: Icons.star,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HostAgencyScreen())),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          GoldPanel(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                GoldTile(icon: Icons.work, label: 'الحقيبة', onTap: () => _soonPage('الحقيبة')),
                GoldTile(icon: Icons.military_tech, label: 'الأوسمة', onTap: () => _soonPage('الأوسمة')),
                GoldTile(icon: Icons.shield, label: 'المستوى', onTap: () => _soonPage('المستوى')),
              ]),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                GoldTile(icon: Icons.workspace_premium, label: 'النبيل', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()))),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          GoldPanel(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            onTap: () => _soonPage('CP'),
            child: Row(children: [
              const Icon(Icons.favorite, color: G.red, size: 34, shadows: [Shadow(color: G.red, blurRadius: 14)]),
              const Spacer(),
              Text('CP', style: G.title(18)),
            ]),
          ),
          const SizedBox(height: 18),
          _row(Icons.person_add_alt_1, 'دعوة صديق', () => _soonPage('دعوة صديق')),
          _row(Icons.add_card, 'شحن الرصيد', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen()))),
          _row(Icons.person_outline, 'ملفي', () => openProfile(context, publicId ?? 0)),
          _row(Icons.settings_outlined, 'الإعدادات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          _row(Icons.event_available, 'التسجيل اليومي', () => showDaily(context)),
          _row(Icons.diamond_outlined, 'إعدادات VIP والنبلاء', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VipScreen()))),
          if (isAdmin) ...[
            _row(Icons.group_add, 'الأعضاء المسموحين', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MembersScreen()))),
            _row(Icons.people, 'إدارة المستخدمين', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersAdminScreen()))),
            _row(Icons.meeting_room, 'إدارة الغرف', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomsAdminScreen()))),
            _row(Icons.receipt_long, 'طلبات الشحن والاشتراك', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentsAdminScreen()))),
            _row(Icons.movie_filter, 'هدايا مخصصة (صور وفيديو)', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomGiftsScreen()))),
            _row(Icons.monetization_on, 'الكوينز اليومية للمستخدمين', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyCoinsScreen()))),
            _row(Icons.campaign, 'إرسال إشعار / إعلان للكل', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnounceAdminScreen()))),
            _row(Icons.tag, 'الأرقام المميزة (إضافة وطلبات)', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrettyAdminScreen()))),
            _row(Icons.image, 'البانرات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BannersScreen()))),
            _row(Icons.filter_frames, 'صندوق الإطارات التجريبية', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FramesBoxScreen()))),
            _row(Icons.dashboard_customize, 'بطاقات الرئيسية', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeCardsAdmin()))),
            _row(Icons.info_outline, 'عن التطبيق', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()))),
          ],
          _row(Icons.logout, 'تسجيل خروج', () { if (!demo) Supabase.instance.client.auth.signOut(); }, tint: const Color(0xFFFF8A8A)),
          ]),
        ),
      );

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
          const HomeCardsStrip(),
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

  void _topPick(String k) {
    switch (k) {
      case 'me':
        setState(() => tab = 2);
        break;
      case 'pop':
        setState(() => tab = 0);
        break;
      case 'events':
        Navigator.push(context, MaterialPageRoute(builder: (_) => EventsPage(onNav: _fromEvents)));
        break;
      case 'chest':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen()));
        break;
      case 'home':
        _create();
        break;
      case 'search':
        _searchRooms();
        break;
    }
  }

  void _fromEvents(String k) {
    Navigator.pop(context);
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) _topPick(k);
    });
  }

  void _searchRooms() {
    showModalBottomSheet(
      context: context,
      backgroundColor: card,
      isScrollControlled: true,
      builder: (ctx) {
        var q = '';
        return StatefulBuilder(builder: (ctx, setS) {
          final list = rooms.where((r) => q.isEmpty || r.name.contains(q)).toList();
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 14, 14, MediaQuery.of(ctx).viewInsets.bottom + 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  autofocus: true,
                  onChanged: (v) => setS(() => q = v.trim()),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن غرفة بالاسم',
                    prefixIcon: const Icon(Icons.search, color: gold),
                    filled: true,
                    fillColor: Colors.black38,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: gold.withOpacity(.4))),
                  ),
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  const Padding(padding: EdgeInsets.all(18), child: Text('مفيش غرفة بالاسم ده', style: TextStyle(color: Colors.white54))),
                for (final r in list.take(8))
                  ListTile(
                    leading: const Icon(Icons.meeting_room, color: gold),
                    title: Text(r.name, style: const TextStyle(color: Colors.white)),
                    subtitle: Text('${r.seats} كرسي', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    onTap: () {
                      Navigator.pop(ctx);
                      openRoom(context, r.id, r.name, r.seats);
                    },
                  ),
              ]),
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        title: const Text('altloo Eg', style: TextStyle(fontWeight: FontWeight.w800, color: G.goldHi, shadows: [Shadow(color: G.gold, blurRadius: 10)])),
        centerTitle: true,
        actions: [
          if (tab == 4) IconButton(icon: const Icon(Icons.settings, color: gold), tooltip: 'الإعدادات', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          const NotifBell(),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TopNav(selected: tab == 2 ? 'me' : 'pop', onPick: _topPick),
        ),
      ),
      floatingActionButton: tab == 0
          ? GestureDetector(
              onTap: _create,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: G.metalGrad,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(.9), blurRadius: 22, offset: const Offset(0, 10)),
                    BoxShadow(color: G.goldBright.withOpacity(.40), blurRadius: 18, spreadRadius: 1),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: const [
                  Icon(Icons.mic, color: Color(0xFF2A1800), size: 20),
                  SizedBox(width: 8),
                  Text('افتح غرفة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, color: Color(0xFF2A1800), fontSize: 15)),
                ]),
              ),
            )
          : null,
      bottomNavigationBar: _bottomBar(),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : [_rooms(), const MessagesTab(), _account()][tab],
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
