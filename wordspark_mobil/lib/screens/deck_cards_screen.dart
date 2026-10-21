import 'package:flutter/material.dart';
import '../services/card_service.dart';
import '../services/activity_service.dart';
import 'learn_screen.dart';

class DeckCardsScreen extends StatefulWidget {
  final Deck deck;

  const DeckCardsScreen({super.key, required this.deck, required deckId, required deckTitle});

  @override
  State<DeckCardsScreen> createState() => _DeckCardsScreenState();
}

class _DeckCardsScreenState extends State<DeckCardsScreen> {
  final ActivityService _activityService = ActivityService();
  final CardService _cardService = CardService();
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
        setState(() {
          _cards = [];
          _isLoading = false;
        });
        return;
      }

      final results = await Future.wait([
        _cardService.getCards(deckId: deckIdInt),
        _activityService.getFavoriteCards(),
      ]);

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

  // Kartı Düzenleme Modalı
  void _showEditCardModal(dynamic card) {
    final frontVal = card['front'] ?? card['front_text'] ?? card['word'] ?? '';
    final backVal = card['back'] ?? card['back_text'] ?? card['translation'] ?? '';
    final exampleVal = card['example'] ?? card['example_sentence'] ?? '';
    final hintVal = card['hint'] ?? card['tag'] ?? '';

    final frontController = TextEditingController(text: frontVal);
    final backController = TextEditingController(text: backVal);
    final exampleController = TextEditingController(text: exampleVal);
    final hintController = TextEditingController(text: hintVal);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Kartı Düzenle",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text("ÖN YÜZ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                TextField(
                  controller: frontController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                const Text("ARKA YÜZ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                TextField(
                  controller: backController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                const Text("ÖRNEK CÜMLE (OPSİYONEL)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                TextField(
                  controller: exampleController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                const Text("ETİKET", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                TextField(
                  controller: hintController,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      final int cardId = int.parse(card['id'].toString());
                      final Map<String, dynamic> updateData = {
                        "front": frontController.text,
                        "back": backController.text,
                        "example": exampleController.text,
                        "hint": hintController.text,
                      };

                      try {
                        await _cardService.updateCard(cardId, updateData);

                        if (mounted) {
                          Navigator.pop(context);
                          await _fetchCards();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Kart başarıyla güncellendi!")),
                          );
                        }
                      } catch (e) {
                        print("KART GÜNCELLEME HATASI: $e");
                        if (mounted) {
                          if (e.toString().contains('401') || e.toString().contains('expired') || e.toString().contains('token')) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Oturum süreniz dolmuş. Lütfen tekrar giriş yapın.")),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Güncelleme başarısız: $e")),
                            );
                          }
                        }
                      }
                    },
                    child: const Text("Değişiklikleri Kaydet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Kartı Silme Onayı
  void _confirmDeleteCard(dynamic card) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Kartı Sil", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Bu kartı silmek istediğinize emin misiniz?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final int cardId = int.parse(card['id'].toString());
              try {
                await _cardService.deleteCard(cardId);
                if (mounted) {
                  _fetchCards();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Kart başarıyla silindi.")),
                  );
                }
              } catch (e) {
                print("Kart silinirken hata: $e");
              }
            },
            child: const Text("Sil", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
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
                      card: card,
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
    required dynamic card,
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: onFavoriteTap,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4.0),
                      child: Icon(
                        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 22,
                        color: isFavorite ? Colors.redAccent : Colors.grey.shade400,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, color: Colors.grey.shade500, size: 22),
                    color: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showEditCardModal(card);
                      } else if (value == 'delete') {
                        _confirmDeleteCard(card);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18, color: Color(0xFF1E293B)),
                            SizedBox(width: 8),
                            Text("Kartı Düzenle", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF1E293B))),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                            SizedBox(width: 8),
                            Text("Kartı Sil", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.redAccent)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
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