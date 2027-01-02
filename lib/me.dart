import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'banners.dart' show BannerItem, loadBanners;
import 'goldtheme.dart';
import 'userframe.dart';
import 'topnav.dart';
import 'starframe.dart';
import 'main.dart' show demo;

/// 1,234,567 style number formatting.
String fmtNum(num n) => n.toInt().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

/// Dark rounded card used by every row on the account screen.
BoxDecoration _rowDeco({bool glow = false}) => BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      gradient: G.panelGrad,
      border: Border.all(color: G.gold.withOpacity(.30), width: 1),
      boxShadow: glow ? G.glow(blur: 12, opacity: .16) : null,
    );

/// Square cover art for a room: our own storage image, else a gold monogram.
class RoomCover extends StatelessWidget {
  final String name;
  final String? url;
  final double size;
  const RoomCover({super.key, required this.name, this.url, this.size = 56});

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(10);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: br,
        border: Border.all(color: G.goldBright.withOpacity(.75), width: 1.2),
        boxShadow: [BoxShadow(color: G.gold.withOpacity(.28), blurRadius: 10)],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: (url != null && url!.isNotEmpty)
            ? Image.network(url!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _mono())
            : _mono(),
      ),
    );
  }

  Widget _mono() => const DecoratedBox(
        decoration: BoxDecoration(gradient: G.metalGrad),
        child: Center(child: Icon(Icons.meeting_room_rounded, size: 26, color: Color(0xFF3A2400))),
      );
}

/// Profile card: avatar on the right, name + badges, coins on the left.
class MeHeader extends StatelessWidget {
  final String name;
  final int publicId;
  final String? avatar;
  final int coins;
  const MeHeader({super.key, required this.name, required this.publicId, required this.avatar, required this.coins});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: _rowDeco(glow: true),
      child: Column(children: [
        Row(children: [
          ValueListenableBuilder<String>(
            valueListenable: myFrame,
            builder: (_, fid, __) => wearsStarFrame(publicId)
                ? SizedBox(
                    height: 74,
                    width: 74,
                    child: OverflowBox(
                      maxWidth: 400,
                      maxHeight: 400,
                      child: StarFrameAvatar(url: avatar, size: 62, fallbackIcon: Icons.person),
                    ),
                  )
                : GoldAvatar(url: avatar, size: 62, crown: true, frame: frameAsset(fid)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(name.isEmpty ? '—' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: G.title(20)),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                GoldPill(text: 'نبيل', icon: Icons.verified, tint: const Color(0xFF0E9F5A)),
                const SizedBox(width: 5),
                GoldPill(text: '$publicId', icon: Icons.star, tint: const Color(0xFF1B3AC9)),
              ]),
              const SizedBox(height: 6),
              Text('ID: $publicId',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFBDBDBD))),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Row(textDirection: TextDirection.ltr, children: [
          const Icon(Icons.local_fire_department, color: Color(0xFFFF8A2B), size: 20),
          const SizedBox(width: 3),
          Text(fmtNum(coins),
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
          const Spacer(),
        ]),
      ]),
    );
  }
}

/// Three tabs: الأخيرة / انضم / متابعة.
class MeTabs extends StatelessWidget {
  final int sel;
  final ValueChanged<int> onPick;
  const MeTabs({super.key, required this.sel, required this.onPick});
  static const labels = ['الأخيرة', 'انضم', 'متابعة'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: G.gold.withOpacity(.18), width: 1))),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => onPick(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(labels[i],
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: sel == i ? FontWeight.w800 : FontWeight.w600,
                        color: sel == i ? G.goldBright : const Color(0xFF9A9A9A),
                        shadows: sel == i ? [Shadow(color: G.gold.withOpacity(.8), blurRadius: 10)] : null,
                      )),
                  const SizedBox(height: 5),
                  Container(
                    width: 46,
                    height: 2.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(colors: [
                        G.gold.withOpacity(0),
                        G.goldBright.withOpacity(sel == i ? 1 : 0),
                        G.gold.withOpacity(0),
                      ]),
                      boxShadow: sel == i ? [BoxShadow(color: G.goldBright.withOpacity(.8), blurRadius: 8)] : null,
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// One list row: cover on the right, name + line, count on the left.
class MeRow extends StatelessWidget {
  final String name;
  final String? cover;
  final String line;
  final String pill;
  final int? count;
  final VoidCallback? onTap;
  const MeRow({super.key, required this.name, required this.line, this.cover, this.pill = 'غرفة', this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: _rowDeco(),
        child: Row(children: [
          RoomCover(name: name, url: cover),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Flexible(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                const SizedBox(width: 6),
                GoldPill(text: pill, icon: Icons.shield, tint: const Color(0xFF0E9F5A)),
              ]),
              const SizedBox(height: 5),
              Text(line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFFAFAFAF))),
            ]),
          ),
          const SizedBox(width: 8),
          if (count != null)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${fmtNum(count!)}',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(width: 3),
              Icon(Icons.people_alt_rounded, color: G.goldBright.withOpacity(.9), size: 17),
            ]),
        ]),
      ),
    );
  }
}

class MePerson {
  final String id, name;
  final String? avatar;
  final int publicId;
  MePerson(this.id, this.name, this.publicId, {this.avatar});
}

class MeRoom {
  final String id, name;
  final String? cover;
  final int seats;
  int inside;
  MeRoom(this.id, this.name, this.seats, {this.cover, this.inside = 0});
}

/// Tabs + room list. Loads its own data (rooms / rooms I sat in / following).
class MeRooms extends StatefulWidget {
  final int publicId;
  final void Function(String roomId, String name, int seats)? onOpen;
  const MeRooms({super.key, required this.publicId, this.onOpen});
  @override
  State<MeRooms> createState() => _MeRoomsState();
}

class _MeRoomsState extends State<MeRooms> {
  int sel = 0;
  bool busy = true;
  List<MeRoom> recent = [], joined = [];
  List<MePerson> following = [];
  bool followErr = false;

  @override
  void initState() {
    super.initState();
    if (demo) {
      final sub = int.tryParse(Uri.base.queryParameters['sub'] ?? '');
      if (sub != null && sub >= 0 && sub < 3) sel = sub;
    }
    _load();
  }

  /// Who I follow: reads the real follows table (first matching id column wins).
  Future<void> _loadFollowing(SupabaseClient c, String uid) async {
    const pairs = [
      ['follower_id', 'following_id'],
      ['follower', 'following'],
      ['from_id', 'to_id'],
      ['user_id', 'target_id'],
      ['owner_id', 'followed_id'],
    ];
    for (final pr in pairs) {
      try {
        final rows = await c.from('follows').select().eq(pr[0], uid);
        final ids = <String>[];
        for (final r in rows) {
          final v = r[pr[1]];
          if (v is String && v.isNotEmpty) ids.add(v);
        }
        if (ids.isEmpty) {
          following = [];
          followErr = false;
          return;
        }
        final profs = await c.from('profiles').select('id,public_id,display_name,avatar_url').inFilter('id', ids);
        following = [
          for (final p in profs)
            MePerson('${p['id']}', '${p['display_name'] ?? '—'}', (p['public_id'] as num?)?.toInt() ?? 0, avatar: p['avatar_url'] as String?)
        ];
        followErr = false;
        return;
      } catch (_) {
        continue;
      }
    }
    followErr = true;
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        recent = [
          MeRoom('1', 'سهرة الشلة', 8, inside: 5),
          MeRoom('2', 'كورة وقهوة', 8, inside: 3),
          MeRoom('3', 'أغاني وطرب', 12, inside: 9),
        ];
        joined = recent.take(2).toList();
        following = [
          MePerson('u1', 'أحمد سيد', 10021),
          MePerson('u2', 'سارة محمد', 10055),
        ];
        busy = false;
      });
      return;
    }
    try {
      final c = Supabase.instance.client;
      final r = await c.from('rooms').select('id,name,seats,cover_url').eq('active', true).order('created_at', ascending: false).limit(30);
      final all = [
        for (final x in r) MeRoom(x['id'], '${x['name']}', (x['seats'] as num?)?.toInt() ?? 0, cover: x['cover_url'] as String?)
      ];
      var mine = <String>{};
      var seats = <String, int>{};
      if (all.isNotEmpty) {
        try {
          final rows = await c.from('room_seats').select('room_id,public_id').inFilter('room_id', all.map((e) => e.id).toList());
          for (final s in rows) {
            final rid = '${s['room_id']}';
            seats[rid] = (seats[rid] ?? 0) + 1;
            if ((s['public_id'] as num?)?.toInt() == widget.publicId) mine.add(rid);
          }
        } catch (_) {}
      }
      for (final m in all) {
        m.inside = seats[m.id] ?? 0;
      }
      await _loadFollowing(c, c.auth.currentUser!.id);
      if (!mounted) return;
      setState(() {
        recent = all;
        joined = all.where((e) => mine.contains(e.id)).toList();
        busy = false;
      });
    } catch (_) {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = sel == 0 ? recent : (sel == 1 ? joined : const <MeRoom>[]);
    final people = sel == 2 ? following : const <MePerson>[];
    final empty = sel == 2 ? (followErr || people.isEmpty) : rooms.isEmpty;
    return Column(children: [
      MeTabs(sel: sel, onPick: (i) => setState(() => sel = i)),
      const SizedBox(height: 10),
      if (busy)
        const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()))
      else if (empty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 26),
          child: Column(children: [
            Icon(sel == 2 ? Icons.person_add_alt : Icons.meeting_room_outlined, color: G.gold.withOpacity(.6), size: 34),
            const SizedBox(height: 8),
            Text(
                sel == 2
                    ? (followErr ? 'تعذر تحميل المتابَعين' : 'لسه مش متابع حد')
                    : 'لسه مفيش غرف هنا',
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF9A9A9A))),
          ]),
        )
      else if (sel == 2)
        for (final p in people)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: MeRow(
              name: p.name,
              cover: p.avatar,
              pill: 'ID ${p.publicId}',
              line: 'بتتابعه',
            ),
          )
      else
        for (final r in rooms)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: MeRow(
              name: r.name,
              cover: r.cover,
              pill: '${r.seats} مقعد',
              line: r.inside > 0 ? '${fmtNum(r.inside)} جوه الغرفة دلوقتي' : 'غرفة صوتية · فاضية دلوقتي',
              count: r.inside,
              onTap: widget.onOpen == null ? null : () => widget.onOpen!(r.id, r.name, r.seats),
            ),
          ),
    ]);
  }
}

/// الفعاليات: full-width banner cards stacked in order.
class EventsPage extends StatefulWidget {
  final void Function(String key)? onNav;
  const EventsPage({super.key, this.onNav});
  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  List<BannerItem> items = [];
  bool busy = true;

  @override
  void initState() {
    super.initState();
    loadBanners().then((v) {
      if (!mounted) return;
      setState(() {
        items = v.where((b) => b.active).toList();
        busy = false;
      });
    });
  }

  Widget _card(BannerItem b) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: G.goldBright.withOpacity(.55), width: 1.2),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.7), blurRadius: 14, offset: const Offset(0, 6)), ...G.glow(blur: 12, opacity: .18)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: AspectRatio(
            aspectRatio: 16 / 6.8,
            child: Stack(fit: StackFit.expand, children: [
              if (b.imageUrl != null && b.imageUrl!.isNotEmpty)
                Image.network(b.imageUrl!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF24170B)))
              else
                const DecoratedBox(decoration: BoxDecoration(gradient: G.panelGrad)),
              if (b.imageUrl == null || b.imageUrl!.isEmpty) ...[
                const DecoratedBox(decoration: BoxDecoration(gradient: G.panelGrad)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(textDirection: TextDirection.ltr, children: [
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(b.title,
                            maxLines: 1,
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Cairo', fontSize: 18, fontWeight: FontWeight.w900, color: G.goldHi, shadows: [Shadow(color: G.gold, blurRadius: 10)])),
                        if (b.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(b.subtitle,
                              maxLines: 1,
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFBFBFBF))),
                        ],
                      ]),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.celebration, color: G.goldBright, size: 30),
                  ]),
                ),
              ],
              if (b.imageUrl != null && b.imageUrl!.isNotEmpty && b.title.isNotEmpty)
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.black.withOpacity(.55),
                      border: Border.all(color: G.goldBright.withOpacity(.6), width: 1),
                    ),
                    child: Text(b.title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: G.goldHi)),
                  ),
                ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: G.gold, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('altloo Eg', style: TextStyle(fontWeight: FontWeight.w800, color: G.goldHi, shadows: [Shadow(color: G.gold, blurRadius: 10)])),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TopNav(selected: 'events', onPick: (k) {
            if (k == 'events') return;
            widget.onNav?.call(k);
          }),
        ),
      ),
      body: busy
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
              itemCount: items.isEmpty ? 1 : items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(children: [
                      Icon(Icons.celebration_outlined, color: G.gold.withOpacity(.6), size: 36),
                      const SizedBox(height: 8),
                      const Text('مفيش فعاليات دلوقتي',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF9A9A9A))),
                    ]),
                  );
                }
                return _card(items[i]);
              },
            ),
    );
  }
}
