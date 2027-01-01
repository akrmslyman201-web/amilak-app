import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _local = FlutterLocalNotificationsPlugin();
const _ringId = 1001;

Future<void> _initLocal() => _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

Future<void> _handle(RemoteMessage m) async {
  final type = m.data['type'];
  if (type == 'stop') {
    await _local.cancel(id: _ringId);
  } else if (type == 'ring') {
    await _local.show(
      id: _ringId,
      title: m.data['title'],
      body: m.data['body'],
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'new_requests_ring',
          'رنة الطلبات الجديدة',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          sound: const UriAndroidNotificationSound(
              'content://settings/system/alarm_alert'),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          additionalFlags: Int32List.fromList(<int>[4]),
          ongoing: true,
          autoCancel: false,
        ),
      ),
    );
  }
}

@pragma('vm:entry-point')
Future<void> backgroundPush(RemoteMessage m) async {
  await _initLocal();
  await _handle(m);
}

Future<void> initPush() async {
  try {
    await Firebase.initializeApp();
    await _initLocal();
    FirebaseMessaging.onBackgroundMessage(backgroundPush);
    FirebaseMessaging.onMessage.listen(_handle);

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
          await _local.cancel(id: _ringId);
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
