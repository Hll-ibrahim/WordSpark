import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../core/api_constants.dart';

class ActivityService {
  final _storage = const FlutterSecureStorage();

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
        final decoded = jsonDecode(response.body);
        if (decoded is List) return decoded;
        if (decoded is Map && decoded['results'] is List) return decoded['results'];
      }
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
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> addFavoriteDeck(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.favoriteDecks),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      if (response.body.contains("UNIQUE constraint") || response.body.contains("unique")) {
        return {"already_favorited": true};
      }

      print("Favori deste eklenemedi: ${response.statusCode}");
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
      return response.statusCode == 204 || response.statusCode == 200;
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
        final decoded = jsonDecode(response.body);
        if (decoded is List) return decoded;
        if (decoded is Map && decoded['results'] is List) return decoded['results'];
      }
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
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> addFavoriteCard(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.favoriteCards),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      if (response.body.contains("UNIQUE constraint") || response.body.contains("unique")) {
        return {"already_favorited": true};
      }

      print("Favori kart eklenemedi: ${response.statusCode}");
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
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      print("Favori kart silme hatası: $e");
      return false;
    }
  }
  // GÜVENLİ ID ÇIKARMA VE TOGGLE YARDIMCILARI

  static int? extractDeckId(dynamic favItem) {
    if (favItem is! Map) return null;
    final d = favItem['deck'] ?? favItem['deck_id'];
    if (d is int) return d;
    if (d is String) return int.tryParse(d);
    if (d is Map && d['id'] != null) return int.tryParse(d['id'].toString());
    return null;
  }

  static int? extractCardId(dynamic favItem) {
    if (favItem is! Map) return null;
    final c = favItem['card'] ?? favItem['card_id'];
    if (c is int) return c;
    if (c is String) return int.tryParse(c);
    if (c is Map && c['id'] != null) return int.tryParse(c['id'].toString());
    return null;
  }

  Future<bool> toggleDeckFavorite(int deckId, bool currentStatus) async {
    try {
      if (!currentStatus) {
        final res = await addFavoriteDeck({'deck': deckId});
        return res != null;
      } else {
        final favs = await getFavoriteDecks();
        if (favs != null) {
          dynamic target;
          for (var item in favs) {
            if (extractDeckId(item) == deckId) {
              target = item;
              break;
            }
          }
          if (target != null && target['id'] != null) {
            final deleted = await deleteFavoriteDeck(int.parse(target['id'].toString()));
            return !deleted;
          } else {
            return false;
          }
        }
        return false;
      }
    } catch (e) {
      print("Toggle Deck Favorite Hatası: $e");
      return currentStatus;
    }
  }

  Future<bool> toggleCardFavorite(int cardId, bool currentStatus) async {
    try {
      if (!currentStatus) {
        final res = await addFavoriteCard({'card': cardId});
        return res != null;
      } else {
        final favs = await getFavoriteCards();
        if (favs != null) {
          dynamic target;
          for (var item in favs) {
            if (extractCardId(item) == cardId) {
              target = item;
              break;
            }
          }
          if (target != null && target['id'] != null) {
            final deleted = await deleteFavoriteCard(int.parse(target['id'].toString()));
            return !deleted;
          } else {
            return false;
          }
        }
        return false;
      }
    } catch (e) {
      print("Toggle Card Favorite Hatası: $e");
      return currentStatus;
    }
  }
  // DECK PROGRESS (Quiz Result ekranı için gerekli)
  Future<List<dynamic>?> getDeckProgress() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.deckProgress),
        headers: await _headers(),
      );

      print("RAW RESPONSE: ${response.body}"); // Gelen ham veriyi görmek için

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(utf8.decode(response.bodyBytes));

        if (decodedData is Map<String, dynamic> && decodedData.containsKey('results')) {
          return decodedData['results'] as List<dynamic>;
        } 
        else if (decodedData is List) {
          return decodedData;
        }
        return [];
      } else {
        print("deck-progress başarısız: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      print("getDeckProgress hatası: $e");
      return [];
    }
  }
  Future<Map<String, dynamic>?> updateDeckProgress(int id, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.deckProgress}$id/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> createDeckProgress(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.deckProgress),
        headers: await _headers(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 201) return jsonDecode(response.body);
      return null;
    } catch (e) {
      return null;
    }
  }
  // STUDY SESSION (Çalışma ve Quiz Sürelerini Doğru Tabloya Kaydetmek İçin)
  Future<Map<String, dynamic>?> createStudySession(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.baseUrl}/activity/study-sessions/"), // StudySession API Endpoint'i
        headers: await _headers(),
        body: jsonEncode(data),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      print("StudySession kayıt hatası: ${response.statusCode} - ${response.body}");
      return null;
    } catch (e) {
      print("StudySession bağlantı hatası: $e");
      return null;
    }
  }
  Future<Map<String, dynamic>?> getProgressSummary() async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.baseUrl}/activity/progress-summary/"),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
      return null;
    } catch (e) {
      print("İlerleme özeti çekme hatası: $e");
      return null;
    }
  }
}