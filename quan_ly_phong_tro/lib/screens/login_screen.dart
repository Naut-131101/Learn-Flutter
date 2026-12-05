import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(color: tone(context, 'green').bg, borderRadius: BorderRadius.circular(28)),
              child: Icon(Icons.apartment_rounded, size: 52, color: cs.primary),
            ),
            const SizedBox(height: 18),
            const Text('Quản lý phòng trọ', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Phòng • Khách • Hóa đơn • Lưu trú', style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: auth.loading ? null : () => context.read<AuthProvider>().signInWithGoogle(),
                icon: auth.loading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.login),
                label: const Text('Đăng nhập với Google'),
              ),
            ),
            if (auth.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(auth.error!, textAlign: TextAlign.center, style: TextStyle(color: cs.error)),
              ),
          ]),
        ),
      ),
    );
  }
}
