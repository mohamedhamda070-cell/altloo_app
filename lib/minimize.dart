import 'package:flutter/material.dart';

import 'main.dart' show HomeScreen, gold;
import 'room.dart' show RoomScreen;

/// Keeps a room alive while the user browses the app: the room route stays
/// in the stack under a second home screen, and a floating bubble brings it back.
final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();

class _Min {
  final String id, name;
  final String Function() title;
  _Min(this.id, this.name, this.title);
}

final ValueNotifier<_Min?> _minimized = ValueNotifier(null);
OverlayEntry? _bubble;

class MinObserver extends NavigatorObserver {
  @override
  void didPop(Route route, Route? previousRoute) {
    if (route.settings.name == 'home_min') _minimized.value = null;
  }
}

String roomRouteName(String id) => 'room:$id';

void openRoom(BuildContext context, String id, String name, int seats) {
  final m = _minimized.value;
  if (m != null) {
    navKey.currentState?.popUntil((r) => r.settings.name == roomRouteName(m.id));
    _minimized.value = null;
    if (m.id != id) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('إنت لسه في غرفة، اخرج منها الأول عشان تدخل غرفة تانية')));
    }
    return;
  }
  Navigator.push(context, MaterialPageRoute(settings: RouteSettings(name: roomRouteName(id)), builder: (_) => RoomScreen(roomId: id, name: name, seats: seats)));
}

void clearMinimized(String roomId) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_minimized.value?.id == roomId) _minimized.value = null;
  });
}

void minimizeRoom(BuildContext context, String id, String name, String Function() title) {
  _minimized.value = _Min(id, name, title);
  final nav = navKey.currentState;
  if (nav == null) return;
  if (_bubble == null && nav.overlay != null) {
    _bubble = OverlayEntry(builder: (_) => ValueListenableBuilder<_Min?>(
          valueListenable: _minimized,
          builder: (ctx, m, __) {
            if (m == null) return const SizedBox.shrink();
            return Positioned(
              left: 12,
              bottom: 96,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () {
                      navKey.currentState?.popUntil((r) => r.settings.name == roomRouteName(m.id));
                      _minimized.value = null;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3E2814),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: gold, width: 1.6),
                        boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 14)],
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.graphic_eq, color: gold, size: 22),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFFFD36B), fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.open_in_full, color: gold, size: 16),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          },
        ));
    nav.overlay!.insert(_bubble!);
  }
  nav.push(MaterialPageRoute(settings: const RouteSettings(name: 'home_min'), builder: (_) => const HomeScreen()));
}
