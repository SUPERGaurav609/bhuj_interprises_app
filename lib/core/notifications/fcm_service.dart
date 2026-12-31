import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../network/api_client.dart';
import '../session/session_manager.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class FcmService {
  FcmService._();

  static final FcmService instance = FcmService._();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  static const MethodChannel _channel = MethodChannel('com.example.aap/media');

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            '';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (title.isEmpty && body.isEmpty) return;
        try {
          await _channel.invokeMethod('showNotification', {
            'title': title.isNotEmpty ? title : 'MediQueue',
            'body': body,
          });
        } catch (_) {
          // Ignore if native channel is unavailable.
        }
      });

      messaging.onTokenRefresh.listen((newToken) {
        _uploadToken(newToken);
      });

      _initialized = true;
      await registerToken();
    } catch (_) {
      // Ignore Firebase init errors on unsupported platforms/emulators.
    }
  }

  Future<void> registerToken() async {
    final authToken = SessionManager.instance.token;
    if (authToken == null || authToken.isEmpty) return;
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null && fcmToken.trim().isNotEmpty) {
        await _uploadToken(fcmToken.trim());
      }
    } catch (_) {
      // Best-effort token registration.
    }
  }

  Future<void> _uploadToken(String fcmToken) async {
    final authToken = SessionManager.instance.token;
    if (authToken == null || authToken.isEmpty || fcmToken.isEmpty) return;
    try {
      await ApiClient.instance.post(
        ApiConfig.fcmToken,
        {'token': fcmToken},
        token: authToken,
      );
    } catch (_) {
      // Best-effort registration.
    }
  }

  Future<void> unregisterToken() async {
    final authToken = SessionManager.instance.token;
    if (authToken == null || authToken.isEmpty) return;
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null && fcmToken.trim().isNotEmpty) {
        await ApiClient.instance.post(
          '${ApiConfig.fcmToken}?_method=DELETE',
          {'token': fcmToken.trim()},
          token: authToken,
        );
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}
