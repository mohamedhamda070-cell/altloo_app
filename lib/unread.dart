import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo;

SupabaseClient get _c => Supabase.instance.client;

/// True when someone sent the signed-in user a message that has not been read
/// yet. The flag lives on the message row (`dms.read`), so it survives an app
/// restart and clears the moment the conversation is opened.
Future<bool> hasUnreadDms() async {
  if (demo) return true;
  try {
    final me = _c.auth.currentUser?.id;
    if (me == null) return false;
    final rows = await _c.from('dms').select('id').eq('to_id', me).eq('read', false).limit(1);
    return (rows as List).isNotEmpty;
  } catch (_) {
    return false;
  }
}

/// Checks the unread state every few seconds while the app is open, so the red
/// dot appears within seconds of a new message without a restart.
class UnreadWatcher extends ValueNotifier<bool> {
  UnreadWatcher() : super(false) {
    _tick();
    _t = Timer.periodic(const Duration(seconds: 8), (_) => _tick());
  }
  Timer? _t;
  bool _busy = false;

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    final v = await hasUnreadDms();
    if (v != value) value = v;
    _busy = false;
  }

  /// Called after a conversation is opened or a message is sent, so the dot
  /// updates without waiting for the next tick.
  Future<void> refresh() => _tick();

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }
}
