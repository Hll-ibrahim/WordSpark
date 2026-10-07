import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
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
  // auth_service.dart içindeki ilgili metot

  Future<bool> updateSettings({
    String? theme,
    bool? studyReminders,
    bool? quizNotifications,
    bool? autoCardTransition,
    int? transitionDuration,
    bool? shuffleCards,
    bool? soundEffects,
    bool? pronunciations,
  }) async {
    try {
      // Token'ı flutter_secure_storage'dan alıyoruz 
      final token = await _storage.read(key: 'access_token');
      
      if (token == null) return false;

      // Sadece gönderilen (null olmayan) değerleri JSON'a ekliyoruz
      final Map<String, dynamic> bodyData = {};
      
      if (theme != null) bodyData['theme'] = theme;
      if (studyReminders != null) bodyData['study_reminders'] = studyReminders;
      if (quizNotifications != null) bodyData['quiz_notifications'] = quizNotifications;
      if (autoCardTransition != null) bodyData['auto_card_transition'] = autoCardTransition;
      if (transitionDuration != null) bodyData['transition_duration'] = transitionDuration;
      if (shuffleCards != null) bodyData['shuffle_cards'] = shuffleCards;
      if (soundEffects != null) bodyData['sound_effects'] = soundEffects;
      if (pronunciations != null) bodyData['pronunciations'] = pronunciations;

      final response = await http.patch(
        Uri.parse(ApiConstants.settings), 
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(bodyData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        debugPrint('Ayarlar güncellenemedi. Status: ${response.statusCode}, Body: ${response.body}');
        return false;
      }
    } catch (e) {
      debugPrint('Settings update error: $e');
      return false;
    }
  }
  // Web'deki profili güncellemek için eklendi

  Future<bool> updateProfile({
    required String username,
    required String firstName,
    required String lastName,
    File? imageFile, 
  }) async {
    try {
      final token = await _storage.read(key: 'access_token'); 
      if (token == null) return false;

      var uri = Uri.parse(ApiConstants.getProfile); 
      
      // Resim göndereceğimiz için MultipartRequest kullanıyoruz. 
      var request = http.MultipartRequest('PUT', uri);
      
      // Yetkilendirme başlığı
      request.headers['Authorization'] = 'Bearer $token';

      // Metin (Text) alanları
      request.fields['username'] = username;
      request.fields['first_name'] = firstName;
      request.fields['last_name'] = lastName;

      // EĞER KULLANICI YENİ BİR RESİM SEÇTİYSE
      if (imageFile != null) {
        // DİKKAT: Buradaki 'profile_image' ismi Django modelindeki isimle BİREBİR aynı olmak zorundadır!
        request.files.add(
          await http.MultipartFile.fromPath(
            'profile_image', 
            imageFile.path,
          ),
        );
      }

      // İsteği gönder
      var response = await request.send();

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        // Eğer hata alırsan terminalde neyin yanlış olduğunu görmek için:
        final errorBody = await response.stream.bytesToString();
        debugPrint('Profil güncelleme hatası: HTTP ${response.statusCode} - $errorBody');
        return false;
      }
    } catch (e) {
      debugPrint('Profil güncelleme catch error: $e');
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