import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../pages/profile_page.dart';

class NotificationService {
  // Key toàn cục gắn vào MaterialApp để chuyển trang từ bất kỳ đâu
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final _fcm = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Thông báo quan trọng',
    description: 'Kênh cho push notification của MiniShop',
    importance: Importance.high,
  );

  Future<void> initialize() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('Quyền notification: ${settings.authorizationStatus}');

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _local.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (resp) {
        // 1. User tap notification khi app đang mở (Foreground)
        print('Tap local notif, payload=${resp.payload}');
        _navigateToRoute(resp.payload);
      },
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    final token = await _fcm.getToken();
    print('FCM token: $token');

    _fcm.onTokenRefresh.listen((newToken) {
      print('Token refresh: $newToken');
    });

    // 2. FOREGROUND: tự vẽ notification và nhét data['route'] vào payload
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n != null) {
        _local.show(
          id: n.hashCode,
          title: n.title,
          body: n.body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              importance: Importance.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          payload: message.data['route'],
        );
      }
    });

    // 3. BACKGROUND-TAP: app chạy nền, user tap notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // 4. TERMINATED: app tắt hẳn, mở lên từ notification
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      // Đợi khung hình đầu tiên render xong rồi mới đẩy trang
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleTap(initialMessage);
      });
    }
  }

  void _handleTap(RemoteMessage message) {
    final route = message.data['route'];
    print('Mở app từ notification, route=$route');
    _navigateToRoute(route);
  }

  void _navigateToRoute(String? route) {
    if (route == null || route.isEmpty) return;

    if (route == '/profile') {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const ProfilePage()),
      );
    }
  }
}