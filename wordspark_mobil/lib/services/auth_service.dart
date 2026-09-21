import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/api_constants.dart';

class AuthService {
  final _storage = const FlutterSecureStorage();

  // 1. Giriş yapıp token'ı güvenli depoya kaydeder
  Future<bool> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": username,
          "password": password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _storage.write(key: 'auth_token', value: data['access']);
        return true;
      } else {
        print("Giriş başarısız. Durum kodu: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("Bağlantı hatası: $e");
      return false;
    }
  }
  // 2. Cihazda kayıtlı token var mı diye okur 
  Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  // 3. Çıkış yapıldığında token'ı cihazdan siler
  Future<void> logout() async {
    await _storage.delete(key: 'auth_token');
  }
}