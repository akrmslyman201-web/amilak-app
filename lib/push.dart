import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> initPush() async {
  try {
    await Firebase.initializeApp();
    final fm = FirebaseMessaging.instance;
    final client = Supabase.instance.client;
    await fm.requestPermission();

    Future<void> save(String? token) async {
      if (token == null || client.auth.currentUser == null) return;
      try {
        await client.rpc('save_token', params: {'t': token});
      } catch (e) {
        debugPrint('push save: $e');
      }
    }

    client.auth.onAuthStateChange.listen((data) async {
      try {
        if (data.event == AuthChangeEvent.signedOut) {
          await fm.deleteToken();
        } else if (client.auth.currentUser != null) {
          await save(await fm.getToken());
        }
      } catch (e) {
        debugPrint('push auth: $e');
      }
    });
    fm.onTokenRefresh.listen(save);
  } catch (e) {
    debugPrint('push init: $e');
  }
}
