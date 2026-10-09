import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'learn_screen.dart'; 

class DeckCardsScreen extends StatelessWidget {
  final Deck deck;

  const DeckCardsScreen({super.key, required this.deck});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> sampleWords = [
      {"front": "Apple", "back": "Elma"},
      {"front": "School", "back": "Okul"},
      {"front": "Book", "back": "Kitap"},
      {"front": "Pencil", "back": "Kalem"},
      {"front": "Table", "back": "Masa"},
      {"front": "Chair", "back": "Sandalye"},
      {"front": "Window", "back": "Pencere"},
      {"front": "Door", "back": "Kapı"},
    ];

    final List<Map<String, dynamic>> dummyCards = List.generate(deck.cardCount, (index) {
      final word = sampleWords[index % sampleWords.length];
      return {
        "front": word["front"],
        "back": word["back"],
        "isFavorite": index % 4 == 0, 
      };
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "${deck.title} (${deck.cardCount})",
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: dummyCards.length,
        itemBuilder: (context, index) {
          final card = dummyCards[index];
          return _buildListItem(
            label: "Kart ${index + 1}",
            frontWord: card["front"],
            backWord: card["back"],
            isFavorite: card["isFavorite"],
          );
        },
      ),
    );
  }

  Widget _buildListItem({required String label, required String frontWord, required String backWord, bool isFavorite = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16), // Kartlar arası boşluk
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst Kısım: Kart Numarası ve Kalp
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade400, fontWeight: FontWeight.w600)),
              InkWell(
                onTap: () {}, 
                child: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: isFavorite ? Colors.redAccent : Colors.grey.shade400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Alt Kısım
          Row(
            children: [
              // İngilizce Kelime
              Expanded(
                child: Text(
                  frontWord, 
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
              ),
              // Ortadaki Dikey Çizgi
              Container(
                width: 1,
                height: 30,
                color: Colors.grey.shade200,
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),
              // Türkçe Kelime
              Expanded(
                child: Text(
                  backWord, 
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}