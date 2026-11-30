import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart' show gold, demo;
import 'wallet.dart';

bool _shown = false;

/// Swipeable promo popup shown once per app launch. X closes it.
void showPromoPopup(BuildContext context) {
  if (_shown) return;
  _shown = true;
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'promo',
    barrierColor: Colors.black87,
    pageBuilder: (ctx, _, __) => const _PromoPopup(),
  );
}

Future<void> _invite(BuildContext context) async {
  String code = '';
  if (!demo) {
    try {
      final c = Supabase.instance.client;
      final p = await c.from('profiles').select('invite_code').eq('id', c.auth.currentUser!.id).single();
      code = '${p['invite_code'] ?? ''}';
    } catch (_) {}
  }
  final text = 'تعالى على altloo Eg، غرف صوتية عربي. حمّل التطبيق: https://github.com/mohamedhamda070-cell/altloo_app/releases/download/latest/altloo-eg.apk${code.isEmpty ? '' : '\nكود الدعوة بتاعي: $code'}';
  await Clipboard.setData(ClipboardData(text: text));
  try {
    await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Directionality(textDirection: TextDirection.rtl, child: Text('اتنسخ نص الدعوة وكمان اتفتح واتساب'))));
  }
}

class _PromoPopup extends StatefulWidget {
  const _PromoPopup();
  @override
  State<_PromoPopup> createState() => _PromoPopupState();
}

class _PromoPopupState extends State<_PromoPopup> {
  final pc = PageController(viewportFraction: .78);
  int i = 0;

  List<List<String>> cards = [
    ['أسطورة', 'الشحن', '💎', 'اشحن وكن من الأساطير', 'recharge'],
    ['Pretty', 'ID', '🛡️', 'رقم مميز يعبّر عنك', 'id'],
    ['دعوة', 'الأصدقاء', '🎁', 'ادعو صحابك وخدوا مكافأة', 'invite'],
  ];

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    if (demo) return;
    try {
      final r = await Supabase.instance.client.from('popup_cards').select('t1,t2,icon,sub,action').eq('active', true).order('sort') as List;
      if (r.isNotEmpty && mounted) {
        setState(() => cards = [for (final x in r) ['${x['t1']}', '${x['t2']}', '${x['icon']}', '${x['sub']}', '${x['action']}']]);
      }
    } catch (_) {}
  }

  Widget _card(List<String> c, bool on) {
    return AnimatedScale(
      scale: on ? 1 : .9,
      duration: const Duration(milliseconds: 250),
      child: GestureDetector(
        onTap: () {
          Navigator.pop(context);
          if (c[4] == 'invite') {
            Navigator.pop(context);
            _invite(context);
            return;
          }
          if (c[4] == 'recharge') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen()));
          } else {
            showDialog(
              context: context,
              builder: (_) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  title: const Text('ID مميز'),
                  content: const Text('عايز رقم مميز؟ ابعت طلب من شاشة الشحن وفريق الإدارة هيتواصل معاك.'),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))],
                ),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF0B0), Color(0xFFC8923A), Color(0xFF7A4A08), Color(0xFFFFD36B)]),
            boxShadow: [BoxShadow(color: gold.withOpacity(.5), blurRadius: 30)],
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const RadialGradient(center: Alignment(0, -.2), radius: 1.1, colors: [Color(0xFF8A1220), Color(0xFF3A0610), Color(0xFF14030A)]),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('👑', style: TextStyle(fontSize: 46, decoration: TextDecoration.none)),
              const SizedBox(height: 6),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF3B8), Color(0xFFFFB02E), Color(0xFF9C5A10)]).createShader(r),
                child: Column(children: [
                  Text(c[0], style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, decoration: TextDecoration.none)),
                  Text(c[1], style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, decoration: TextDecoration.none)),
                ]),
              ),
              const SizedBox(height: 14),
              Text(c[2], style: const TextStyle(fontSize: 70, decoration: TextDecoration.none)),
              const SizedBox(height: 10),
              Text(c[3], textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFE08A), fontSize: 16, fontWeight: FontWeight.bold, decoration: TextDecoration.none)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        type: MaterialType.transparency,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(
            height: h * .62,
            child: PageView.builder(
              controller: pc,
              itemCount: cards.length,
              onPageChanged: (v) => setState(() => i = v),
              itemBuilder: (_, k) => Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8), child: _card(cards[k], k == i)),
            ),
          ),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int k = 0; k < cards.length; k++)
              Container(margin: const EdgeInsets.all(4), width: 9, height: 9, decoration: BoxDecoration(shape: BoxShape.circle, color: k == i ? Colors.white : Colors.white30)),
          ]),
          const SizedBox(height: 16),
          IconButton(
            iconSize: 52,
            onPressed: () => Navigator.pop(context),
            icon: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)), padding: const EdgeInsets.all(4), child: const Icon(Icons.close, color: Colors.white, size: 36)),
          ),
        ]),
      ),
    );
  }
}
