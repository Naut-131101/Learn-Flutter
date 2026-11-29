import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'token_store.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  /// Đăng nhập Google -> Firebase -> lưu Firebase ID Token vào máy
  Future<User> signInWithGoogle() async {
    // 1. Mở hộp chọn tài khoản Google (API v7)
    final googleUser = await GoogleSignIn.instance.authenticate();

    // 2. Lấy idToken của Google
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) {
      throw Exception('Không lấy được idToken Google (kiểm tra serverClientId)');
    }

    // 3. Đổi sang Firebase credential rồi đăng nhập Firebase
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCred = await _auth.signInWithCredential(credential);
    final user = userCred.user!;

    // 4. Lấy thẳng Firebase ID token để lưu (bỏ qua bước gọi backend)
    final firebaseIdToken = await user.getIdToken();
    if (firebaseIdToken == null) {
      throw Exception('Không lấy được Firebase ID Token');
    }
    await TokenStore.save(firebaseIdToken);

    return user;
  }

  /// Logout: xoá sạch Firebase + Google + Token
  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
    await TokenStore.clear();
  }
}