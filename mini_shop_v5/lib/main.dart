import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';
import 'auth/auth_gate.dart';
import 'notifications/fcm_background_handler.dart';
import 'notifications/notification_service.dart';
import 'pages/home_page.dart';

const serverClientId = '418362050935-169grkcrf52ddqq1j25liokrn7bp3tk4.apps.googleusercontent.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Đăng ký handler nền NGAY sau init Firebase, TRƯỚC runApp
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService().initialize();

  try {
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
  } catch (e) {
    debugPrint('Lỗi khởi tạo GoogleSignIn: $e');
  }

  runApp(const MiniShopApp());
}

class MiniShopApp extends StatelessWidget {
  const MiniShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotificationService.navigatorKey, // <-- Thêm dòng này
      title: 'MiniShop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const HomePage(),
    );
  }
}