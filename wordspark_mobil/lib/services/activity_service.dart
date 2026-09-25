import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../core/api_constants.dart';

class ActivityService {
  final _storage = const FlutterSecureStorage();
  
  // ORTAK HEADER
  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'access_token');

    return {
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

  // FAVORITE DECKS
  Future<List<dynamic>?> getFavoriteDecks() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.favoriteDecks),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Favori desteler alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori deste bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getFavoriteDeck(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.favoriteDecks}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Favori deste alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori deste detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> addFavoriteDeck(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.favoriteDecks),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Favori deste eklenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori deste ekleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteFavoriteDeck(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.favoriteDecks}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Favori deste silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Favori deste silme hatası: $e");
      return false;
    }
  }
  // FAVORITE CARDS
  Future<List<dynamic>?> getFavoriteCards() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.favoriteCards),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Favori kartlar alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori kart bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getFavoriteCard(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.favoriteCards}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Favori kart alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori kart detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> addFavoriteCard(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.favoriteCards),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Favori kart eklenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Favori kart ekleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteFavoriteCard(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.favoriteCards}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Favori kart silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Favori kart silme hatası: $e");
      return false;
    }
  }
  // DECK PROGRESS
  Future<List<dynamic>?> getDeckProgress() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.deckProgress),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste ilerlemeleri alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste ilerleme bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getDeckProgressDetail(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.deckProgress}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste ilerlemesi alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste ilerleme detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createDeckProgress(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.deckProgress),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Deste ilerlemesi oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste ilerleme oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateDeckProgress(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.deckProgress}$id/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste ilerlemesi güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste ilerleme güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteDeckProgress(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.deckProgress}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Deste ilerlemesi silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Deste ilerleme silme hatası: $e");
      return false;
    }
  }
  // CARD PROGRESS
  Future<List<dynamic>?> getCardProgress() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.cardProgress),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart ilerlemeleri alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart ilerleme bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCardProgressDetail(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.cardProgress}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart ilerlemesi alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart ilerleme detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createCardProgress(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.cardProgress),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Kart ilerlemesi oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart ilerleme oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateCardProgress(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.cardProgress}$id/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart ilerlemesi güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart ilerleme güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteCardProgress(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.cardProgress}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Kart ilerlemesi silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Kart ilerleme silme hatası: $e");
      return false;
    }
  }
  // LEARNING ACTIVITIES

  Future<List<dynamic>?> getLearningActivities() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.learningActivities),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Aktiviteler alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Aktivite bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getLearningActivity(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.learningActivities}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Aktivite alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Aktivite detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createLearningActivity(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.learningActivities),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Aktivite oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Aktivite oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateLearningActivity(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.learningActivities}$id/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Aktivite güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Aktivite güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteLearningActivity(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.learningActivities}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Aktivite silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Aktivite silme hatası: $e");
      return false;
    }
  }

  // STUDY SESSIONS
  Future<List<dynamic>?> getStudySessions() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.studySessions),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Çalışma oturumları alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Study session bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getStudySession(int id) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.studySessions}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Çalışma oturumu alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Study session detay hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createStudySession(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.studySessions),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Çalışma oturumu oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Study session oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateStudySession(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.studySessions}$id/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Çalışma oturumu güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Study session güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteStudySession(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.studySessions}$id/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Çalışma oturumu silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Study session silme hatası: $e");
      return false;
    }
  }
}