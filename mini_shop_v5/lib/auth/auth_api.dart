import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthApi {
  // 10.0.2.2 là địa chỉ trỏ về localhost của máy tính từ trình giả lập Android
  static const String baseUrl = 'http://10.0.2.2:3000';

  /// Gửi Firebase idToken, nhận về app JWT do backend cấp
  Future<String> exchangeFirebaseToken(String firebaseIdToken) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/google'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'idToken': firebaseIdToken}),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final jwt = data['token'] as String?;
      if (jwt == null) throw Exception('Backend không trả về token');
      return jwt;
    }
    throw Exception('Đăng nhập thất bại (server ${res.statusCode}): ${res.body}');
  }
}