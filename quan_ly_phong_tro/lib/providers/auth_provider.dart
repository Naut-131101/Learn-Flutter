import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthProvider extends ChangeNotifier {
  static const String? _webClientId = null; // Nếu đăng nhập lỗi: dán Web client ID (OAuth) vào đây
  final _auth = FirebaseAuth.instance;
  bool _init = false;
  bool loading = false;
  String? error;

  User? get user => _auth.currentUser;
  Stream<User?> get userChanges => _auth.authStateChanges();

  Future<void> signInWithGoogle() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (!_init) {
        await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
        _init = true;
      }
      final acc = await GoogleSignIn.instance.authenticate();
      final idToken = acc.authentication.idToken;
      final cred = GoogleAuthProvider.credential(idToken: idToken);
      await _auth.signInWithCredential(cred);
    } catch (e) {
      error = 'Đăng nhập thất bại: $e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
