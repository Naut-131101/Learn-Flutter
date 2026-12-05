import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/building_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/issue_provider.dart';
import 'providers/invoice_provider.dart';
import 'providers/room_provider.dart';
import 'providers/stay_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const App());
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: b),
    scaffoldBackgroundColor: dark ? const Color(0xFF0F1514) : const Color(0xFFF2F6F5),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          shape: shape, minimumSize: const Size(64, 48), textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          shape: shape, minimumSize: const Size(64, 48), textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, theme, __) => MaterialApp(
          title: 'Quản lý phòng trọ',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: theme.mode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

/// Chưa đăng nhập -> LoginScreen. Đã đăng nhập -> tạo các provider dữ liệu theo uid.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return StreamBuilder<User?>(
      stream: auth.userChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final u = snap.data;
        if (u == null) return const LoginScreen();
        return _Scope(key: ValueKey(u.uid), uid: u.uid);
      },
    );
  }
}

class _Scope extends StatefulWidget {
  final String uid;
  const _Scope({super.key, required this.uid});
  @override
  State<_Scope> createState() => _ScopeState();
}

class _ScopeState extends State<_Scope> {
  late final FirestoreService svc = FirestoreService(widget.uid);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BuildingProvider(svc)),
        ChangeNotifierProvider(create: (_) => RoomProvider(svc)),
        ChangeNotifierProvider(create: (_) => StayProvider(svc)),
        ChangeNotifierProvider(create: (_) => InvoiceProvider(svc)),
        ChangeNotifierProvider(create: (_) => ExpenseProvider(svc)),
        ChangeNotifierProvider(create: (_) => IssueProvider(svc)),
      ],
      child: const HomeScreen(),
    );
  }
}
