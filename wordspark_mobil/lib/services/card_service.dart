import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../core/api_constants.dart';

class CardService {
  final _storage = const FlutterSecureStorage();
  // ORTAK HEADER
  Future<Map<String, String>> _headers() async {
    final token = await _storage.read(key: 'access_token');

    return {
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }
  // CATEGORY
  Future<List<dynamic>?> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.categories),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(utf8.decode(response.bodyBytes));
        
        if (decodedData is Map<String, dynamic> && decodedData.containsKey('results')) {
          return decodedData['results'];
        } 
        else if (decodedData is List) {
          return decodedData;
        }
      }

      print("Kategoriler alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kategori bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createCategory(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.categories),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Kategori oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kategori oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateCategory(
    int categoryId,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.categories}$categoryId/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kategori güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kategori güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteCategory(int categoryId) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.categories}$categoryId/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Kategori silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Kategori silme hatası: $e");
      return false;
    }
  }
  // DECK
  Future<List<dynamic>?> getDecks() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.decks),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        final decodedData = jsonDecode(utf8.decode(response.bodyBytes));
      
        if (decodedData is Map<String, dynamic> && decodedData.containsKey('results')) {
          return decodedData['results'];
        } 
        else if (decodedData is List) {
          return decodedData;
        }
      }

      print("Desteler alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> getDeck(int deckId) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.decks}$deckId/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste detay bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createDeck(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.decks),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Deste oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateDeck(
    int deckId,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.put(
        Uri.parse("${ApiConstants.decks}$deckId/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteDeck(int deckId) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.decks}$deckId/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Deste silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Deste silme hatası: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>?> favoriteDeck(int deckId) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.decks}$deckId/favorite/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Deste favori işlemi başarısız: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Deste favori bağlantı hatası: $e");
      return null;
    }
  }
  // CARD
  Future<List<dynamic>?> getCards({int? deckId}) async {
    try {
      String url = ApiConstants.cards;
      
      if (deckId != null) {
        url += '?deck=$deckId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: await _headers(),
      );
      
      if (response.statusCode == 200) {
        final decodedData = jsonDecode(response.body);
        
        if (decodedData is Map<String, dynamic> && decodedData.containsKey('results')) {
          return decodedData['results'] as List<dynamic>;
        } else if (decodedData is List<dynamic>) {
          return decodedData;
        }
      }
      return [];
    } catch (e) {
      print("Kart bağlantı hatası: $e");
      return null;
    }
  }
  
  Future<Map<String, dynamic>?> getCard(int cardId) async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.cards}$cardId/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart detay bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> createCard(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.cards),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Kart oluşturulamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart oluşturma hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateCard(
    int cardId,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await http.patch(
        Uri.parse("${ApiConstants.cards}$cardId/"),
        headers: await _headers(),
        body: jsonEncode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }

      print("Kart güncellenemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart güncelleme hatası: $e");
      return null;
    }
  }

  Future<bool> deleteCard(int cardId) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConstants.cards}$cardId/"),
        headers: await _headers(),
      );

      if (response.statusCode == 204) {
        return true;
      }

      print("Kart silinemedi: ${response.statusCode}");
      print(response.body);
      return false;
    } catch (e) {
      print("Kart silme hatası: $e");
      return false;
    }
  }

  Future<Map<String, dynamic>?> reviewCard(
    int cardId,
    bool isKnown,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.cards}$cardId/review/"),
        headers: await _headers(),
        body: jsonEncode({
          "is_known": isKnown,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart değerlendirme başarısız: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart review bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> favoriteCard(int cardId) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.cards}$cardId/favorite/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Kart favori işlemi başarısız: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Kart favori bağlantı hatası: $e");
      return null;
    }
  }
  // QUIZ

  Future<List<dynamic>?> getQuizzes() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.quizzes),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Quizler alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Quiz bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> startQuiz(int deckId) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.startQuiz}?deck_id=$deckId"),
        headers: await _headers(),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Quiz başlatılamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Quiz başlatma bağlantı hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> answerQuestion(
    int quizId,
    int questionId,
    String userAnswer,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.quizzes}$quizId/answer/"),
        headers: await _headers(),
        body: jsonEncode({
          "question_id": questionId,
          "user_answer": userAnswer,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }

      print("Cevap gönderilemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Cevap gönderme hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> submitQuiz(
    int quizId,
    List<Map<String, dynamic>> answers,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.quizzes}$quizId/submit/"),
        headers: await _headers(),
        body: jsonEncode({
          "answers": answers,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Quiz gönderilemedi: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Quiz gönderme hatası: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> completeQuiz(int quizId) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConstants.quizzes}$quizId/complete/"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Quiz tamamlanamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Quiz tamamlama hatası: $e");
      return null;
    }
  }
  // DASHBOARD
  Future<Map<String, dynamic>?> getDashboard() async {
    try {
      final response = await http.get(
        Uri.parse(ApiConstants.dashboard),
        headers: await _headers(),
      );
      print('DASHBOARD VERİSİ: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      print("Dashboard alınamadı: ${response.statusCode}");
      print(response.body);
      return null;
    } catch (e) {
      print("Dashboard bağlantı hatası: $e");
      return null;
    }
  }
}