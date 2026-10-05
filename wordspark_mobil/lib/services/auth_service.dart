import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_constants.dart';

class AuthService {
  final _storage = const FlutterSecureStorage();

  // GİRİŞ
  Future<bool> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "username": username,
          "password": password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        await _storage.write(
          key: 'access_token',
          value: data['access'],
        );

        await _storage.write(
          key: 'refresh_token',
          value: data['refresh'],
        );

        return true;
      }

      print("Giriş başarısız: ${response.statusCode}");
      print(response.body);

      return false;
    } catch (e) {
      print("Giriş bağlantı hatası: $e");
      return false;
    }
  }

  // KAYIT
  Future<bool> register(
    String username,
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.register),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "username": username,
          "email": email,
          "password": password,
        }),
      );

      if (response.statusCode == 201) {
        return true;
      }

      print("Kayıt başarısız: ${response.statusCode}");
      print(response.body);

      return false;
    } catch (e) {
      print("Kayıt bağlantı hatası: $e");
      return false;
    }
  }

  // E-POSTA DOĞRULAMA
  Future<bool> verifyEmail(
    String email,
    String code,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.verifyEmail),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "email": email,
          "code": code,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      }

      print("Doğrulama başarısız: ${response.statusCode}");
      print(response.body);

      return false;
    } catch (e) {
      print("Doğrulama bağlantı hatası: $e");
      return false;
    }
  }

  // ŞİFRE SIFIRLAMA
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.passwordReset),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ACCESS TOKEN YENİLEME
  Future<bool> refreshToken() async {
    try {
      final refreshToken = await _storage.read(
        key: 'refresh_token',
      );

      if (refreshToken == null) {
        return false;
      }

      final response = await http.post(
        Uri.parse(ApiConstants.refreshToken),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "refresh": refreshToken,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        await _storage.write(
          key: 'access_token',
          value: data['access'],
        );

        return true;
      }

      return false;
    } catch (e) {
      print("Token yenileme hatası: $e");
      return false;
    }
  }

  // TOKEN AL
  Future<String?> getToken() async {
    return await _storage.read(
      key: 'access_token',
    );
  }

  // AYARLARI GETİR
  Future<Map<String, dynamic>?> getSettings() async {
    try {
      final token = await getToken();

      if (token == null) {
        return null;
      }

      final response = await http.get(
        Uri.parse(ApiConstants.settings),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Ayarlar alınamadı: ${response.statusCode}");
      print(response.body);

      return null;
    } catch (e) {
      print("Ayarlar bağlantı hatası: $e");
      return null;
    }
  }

  // PROFİL BİLGİLERİNİ GETİR
  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final token = await getToken();
      if (token == null) return null;

      final response = await http.get(
        Uri.parse(ApiConstants.getProfile),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      
      print("Profil bilgileri alınamadı: ${response.statusCode}");
      return null;
    } catch (e) {
      print("Profil çekme bağlantı hatası: $e");
      return null;
    }
  }

  // AYARLARI GÜNCELLE
  Future<bool> updateSettings({
    String? theme,
    bool? studyReminders,
    bool? quizNotifications,
    int? transitionDuration,
  }) async {
    try {
      final token = await getToken();

      if (token == null) {
        return false;
      }

      final Map<String, dynamic> body = {};

      if (theme != null) {
        body['theme'] = theme;
      }

      if (studyReminders != null) {
        body['study_reminders'] = studyReminders;
      }

      if (quizNotifications != null) {
        body['quiz_notifications'] = quizNotifications;
      }

      if (transitionDuration != null) {
        body['transition_duration'] = transitionDuration;
      }

      final response = await http.post(
        Uri.parse(ApiConstants.settings),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return true;
      }

      print("Ayarlar güncellenemedi: ${response.statusCode}");
      print(response.body);

      return false;
    } catch (e) {
      print("Ayar güncelleme bağlantı hatası: $e");
      return false;
    }
  }
  // Web'deki profili güncellemek için eklendi

  Future<bool> updateProfile({
    required String username,
    required String firstName,
    required String lastName,
    dynamic imageFile, 
  }) async {
    try {
      final token = await getToken();
      if (token == null) return false;

      var request = http.MultipartRequest(
        'PUT', 
        Uri.parse(ApiConstants.getProfile), 
      );

      request.headers.addAll({
        'Authorization': 'Bearer $token',
      });

      request.fields['username'] = username;
      request.fields['first_name'] = firstName;
      request.fields['last_name'] = lastName;

      if (imageFile != null) {
        XFile file = imageFile as XFile; 
        final bytes = await file.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'profile_image', 
            bytes,
            filename: file.name,
          ),
        );
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print("Profil başarıyla güncellendi!");
        return true;
      }
      
      print("Güncelleme başarısız: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Profil güncellenirken hata: $e");
      return false;
    }
  }
  // ŞİFRE DEĞİŞTİRME FONKSİYONU
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final token = await getToken(); 

    if (token == null) {
      throw Exception('Oturum bulunamadı. Lütfen tekrar giriş yapın.');
    }

    final response = await http.post(
      Uri.parse(ApiConstants.changePassword),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Şifre değiştirilemedi. Mevcut şifrenizi doğru girdiğinizden emin olun.');
    }
  }

  // ÇIKIŞ
  Future<void> logout() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
  }
}