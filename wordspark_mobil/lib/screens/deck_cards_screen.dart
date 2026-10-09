import 'package:flutter/material.dart';
import '../services/card_service.dart';
import 'learn_screen.dart'; 

class DeckCardsScreen extends StatefulWidget {
  final Deck deck;

  const DeckCardsScreen({super.key, required this.deck});

  @override
  State<DeckCardsScreen> createState() => _DeckCardsScreenState();
}

class _DeckCardsScreenState extends State<DeckCardsScreen> {
  List<dynamic> _cards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCards();
  }

  // --- API'DEN KARTLARI ÇEKEN FONKSİYON ---
  Future<void> _fetchCards() async {
    try {
      final fetchedCards = await CardService().getCards(deckId: int.parse(widget.deck.id));
      if (mounted) {
        setState(() {
          _cards = fetchedCards ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      print("Kartlar çekilirken hata oluştu: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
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
          "${widget.deck.title} (${_cards.length})", // API'den gelen sayıya bağlandı
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator()) // Yüklenirken dönen çark
          : _cards.isEmpty
              ? const Center(
                  child: Text(
                    "Bu destede henüz hiç kart yok.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _cards.length,
                  itemBuilder: (context, index) {
                    final card = _cards[index];
                    return _buildListItem(
                      label: "Kart ${index + 1}",
                      frontWord: card["front"] ?? '',
                      backWord: card["back"] ?? '',
                      isFavorite: card["is_favorited"] ?? false,
                    );
                  },
                ),
    );
  }
  Widget _buildListItem({required String label, required String frontWord, required String backWord, bool isFavorite = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16), 
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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