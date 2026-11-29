import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'members.dart';
import 'room.dart';

const supabaseUrl = 'https://xqnkufiguoksdvlrfjqr.supabase.co';
const supabaseKey = 'sb_publishable_QX_rqKTHoSZNtPXOB8GIjg_IdYG3EZH';
const demo = bool.fromEnvironment('DEMO');
const demoSignedIn = bool.fromEnvironment('DEMO_IN');
const demoRoom = bool.fromEnvironment('DEMO_ROOM');
const demoGifts = bool.fromEnvironment('DEMO_GIFTS');
const demoMembers = bool.fromEnvironment('DEMO_MEMBERS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!demo) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }
  runApp(const AltlooApp());
}

class AltlooApp extends StatelessWidget {
  const AltlooApp({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = const ColorScheme.dark(
      primary: Colors.white,
      onPrimary: Colors.black,
      surface: Colors.black,
      onSurface: Colors.white,
      secondaryContainer: Colors.white,
      onSecondaryContainer: Colors.black,
    );
    return MaterialApp(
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
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black, foregroundColor: Colors.white),
        cardColor: const Color(0xFF111111),
      ),
      home: const Gate(),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    if (demo && demoMembers) return const MembersScreen();
    if (demo && demoRoom) return const RoomScreen(roomId: 'x', name: 'سهرة الشلة', seats: 8);
    if (demo) return demoSignedIn ? const HomeScreen() : const SignInScreen();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snap) {
        final s = Supabase.instance.client.auth.currentSession;
        if (s == null && snap.hasError) {
          return const SignInScreen(error: 'الإيميل ده مش مسموح له يدخل. اطلب من صاحب التطبيق يضيفك.');
        }
        return s == null ? const SignInScreen() : const HomeScreen();
      },
    );
  }
}

class SignInScreen extends StatelessWidget {
  final String? error;
  const SignInScreen({super.key, this.error});
  Future<void> _google() async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'altlooeg://login-callback',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/logo.jpg', height: 190),
              ),
              const SizedBox(height: 28),
              const Text('altloo Eg',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('غرف صوتية. اتكلم مع أصحابك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.white70)),
              if (error != null) ...[
                const SizedBox(height: 20),
                Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent, fontSize: 15)),
              ],
              const SizedBox(height: 40),
              FilledButton.icon(
                onPressed: _google,
                style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30))),
                icon: const Icon(Icons.login),
                label: const Text('تسجيل الدخول بجوجل',
                    style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoomItem {
  final String id, name;
  final int seats;
  RoomItem(this.id, this.name, this.seats);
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
  bool isAdmin = demo;
  List<RoomItem> rooms = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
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
    final r = await c
        .from('rooms')
        .select('id,name,seats')
        .eq('active', true)
        .order('created_at', ascending: false);
    setState(() {
      publicId = p['public_id'] as int;
      name = p['display_name'] as String;
      isAdmin = p['role'] == 'owner' || p['role'] == 'admin';
      coins = (w['balance'] as num).toInt();
      rooms = [for (final x in r) RoomItem(x['id'], x['name'], x['seats'])];
      loading = false;
    });
  }

  String _fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  Future<void> _create() async {
    final ctl = TextEditingController();
    final n = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('غرفة جديدة'),
        content: TextField(
            controller: ctl,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'اسم الغرفة')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, ctl.text.trim()),
              child: const Text('إنشاء')),
        ],
      ),
    );
    if (n == null || n.isEmpty || demo) return;
    final c = Supabase.instance.client;
    await c.from('rooms').insert({'owner_id': c.auth.currentUser!.id, 'name': n});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('altloo Eg'),
        actions: [
          if (isAdmin)
            IconButton(
                tooltip: 'الأعضاء',
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MembersScreen())),
                icon: const Icon(Icons.group_add)),
          IconButton(
              onPressed: demo ? null : () => Supabase.instance.client.auth.signOut(),
              icon: const Icon(Icons.logout)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.mic),
        label: const Text('افتح غرفة'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: Colors.white24)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      const CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, color: Colors.black, size: 32)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name,
                                  style: const TextStyle(
                                      fontSize: 20, fontWeight: FontWeight.bold)),
                              Text('ID: $publicId',
                                  style: const TextStyle(color: Colors.white70)),
                            ]),
                      ),
                      Column(children: [
                        const Icon(Icons.monetization_on, color: Colors.amber),
                        Text(_fmt(coins ?? 0),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('الغرف المفتوحة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (rooms.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                          child: Text('لسه مفيش غرف. افتح أول غرفة!',
                              style: TextStyle(color: Colors.white54)))),
                for (final r in rooms)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.graphic_eq),
                      title: Text(r.name),
                      subtitle: Text('${r.seats} مقاعد'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => RoomScreen(
                                  roomId: r.id, name: r.name, seats: r.seats))),
                    ),
                  ),
              ],
            ),
    );
  }
}
