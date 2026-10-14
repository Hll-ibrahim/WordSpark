import 'package:flutter/material.dart';
import '../services/card_service.dart';
import '../services/activity_service.dart';
import 'learn_screen.dart';

class DeckCardsScreen extends StatefulWidget {
  final Deck deck;

  const DeckCardsScreen({super.key, required this.deck});

  @override
  State<DeckCardsScreen> createState() => _DeckCardsScreenState();
}

class _DeckCardsScreenState extends State<DeckCardsScreen> {
  final ActivityService _activityService = ActivityService();
  List<dynamic> _cards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCards();
  }

  Future<void> _fetchCards() async {
    try {
      final int? deckIdInt = int.tryParse(widget.deck.id);
      if (deckIdInt == null) {
        // Eğer sanal deste id'si ise (örneğin favoriler ekranından geldiyse)
        setState(() {
          _cards = [];
          _isLoading = false;
        });
        return;
      }

      final results = await Future.wait([
        CardService().getCards(deckId: deckIdInt),
        _activityService.getFavoriteCards(),
      ]);

      // DRF pagination (results) veya düz liste ihtimaline karşı güvenli okuma
      dynamic rawCards = results[0];
      List<dynamic> fetchedCards = [];
      if (rawCards is List) {
        fetchedCards = rawCards;
      } else if (rawCards is Map && rawCards['results'] is List) {
        fetchedCards = rawCards['results'];
      }

      final favCards = results[1] ?? [];
      final Set<int> favCardIds = {};
      for (var item in favCards) {
        final id = ActivityService.extractCardId(item);
        if (id != null) favCardIds.add(id);
      }

      for (var card in fetchedCards) {
        if (card is Map) {
          final int cId = int.tryParse(card['id'].toString()) ?? 0;
          card['is_favorited'] = (card['is_favorited'] == true) || favCardIds.contains(cId);
        }
      }

      if (mounted) {
        setState(() {
          _cards = fetchedCards;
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

  Future<void> _toggleCardFavorite(int index) async {
    final card = _cards[index];
    final int cardId = int.parse(card['id'].toString());
    final bool oldStatus = card['is_favorited'] ?? false;

    setState(() {
      _cards[index]['is_favorited'] = !oldStatus;
    });

    final bool newStatus = await _activityService.toggleCardFavorite(cardId, oldStatus);

    if (mounted && newStatus != !oldStatus) {
      setState(() {
        _cards[index]['is_favorited'] = newStatus;
      });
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
          "${widget.deck.title} (${_cards.length})",
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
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
                      onFavoriteTap: () => _toggleCardFavorite(index),
                    );
                  },
                ),
    );
  }

  Widget _buildListItem({
    required String label,
    required String frontWord,
    required String backWord,
    bool isFavorite = false,
    required VoidCallback onFavoriteTap,
  }) {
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
              GestureDetector(
                onTap: onFavoriteTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Icon(
                    isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 22,
                    color: isFavorite ? Colors.redAccent : Colors.grey.shade400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  frontWord,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: Colors.grey.shade200,
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),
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