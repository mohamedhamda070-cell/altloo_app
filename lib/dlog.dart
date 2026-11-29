import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo;

/// Sends a short step message to the backend so crashes can be diagnosed.
Future<void> dlog(String m) async {
  if (demo) return;
  try {
    await Supabase.instance.client
        .from('client_logs')
        .insert({'msg': m.length > 400 ? m.substring(0, 400) : m});
  } catch (_) {}
}
