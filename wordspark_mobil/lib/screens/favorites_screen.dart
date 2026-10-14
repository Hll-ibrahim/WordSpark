import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/activity_service.dart';
import '../services/card_service.dart';
import 'learn_screen.dart';
import 'deck_detail_screen.dart';
import 'study_screen.dart';
import 'quiz_screen.dart'; 

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => FavoritesScreenState();
}

class FavoritesScreenState extends State<FavoritesScreen> {
  final ActivityService _activityService = ActivityService();
  final CardService _cardService = CardService();

  bool _isLoading = true;
  List<Deck> _favoriteDecks = [];
  List<Map<String, dynamic>> _favoriteCards = [];

  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _activityService.getFavoriteDecks(),
        _activityService.getFavoriteCards(),
        _cardService.getDecks(),
        _cardService.getCategories(),
        _cardService.getCards(),
      ]);

      final rawFavDecks = results[0] ?? [];
      final rawFavCards = results[1] ?? [];
      final allDecks = results[2] ?? [];
      final allCategories = results[3] ?? [];
      final allCards = results[4] ?? [];

      final Map<int, String> categoryMap = {};
      for (var cat in allCategories) {
        if (cat is Map && cat['id'] != null) {
          final int? cId = int.tryParse(cat['id'].toString());
          if (cId != null) {
            categoryMap[cId] = cat['name']?.toString() ?? 'Genel';
          }
        }
      }

      final Map<int, dynamic> deckMap = {};
      for (var d in allDecks) {
        if (d is Map && d['id'] != null) {
          final int? dId = int.tryParse(d['id'].toString());
          if (dId != null) deckMap[dId] = d;
        }
      }

      final List<Deck> parsedDecks = [];
      for (var fav in rawFavDecks) {
        final int? dId = ActivityService.extractDeckId(fav);
        final deckData = fav['deck'] is Map ? fav['deck'] : (dId != null ? deckMap[dId] : null);
        if (deckData != null && deckData is Map) {
          parsedDecks.add(_mapJsonToDeck(deckData, categoryMap));
        }
      }

      final Map<int, dynamic> cardMap = {};
      for (var c in allCards) {
        if (c is Map && c['id'] != null) {
          final int? cId = int.tryParse(c['id'].toString());
          if (cId != null) cardMap[cId] = c;
        }
      }

      final List<Map<String, dynamic>> parsedCards = [];
      for (var fav in rawFavCards) {
        final int? cId = ActivityService.extractCardId(fav);
        final cardData = fav['card'] is Map ? fav['card'] : (cId != null ? cardMap[cId] : null);
        if (cardData != null && cardData is Map) {
          final int? deckId = int.tryParse(cardData['deck'].toString());
          final deckObj = deckId != null ? deckMap[deckId] : null;
          parsedCards.add({
            'fav_id': fav['id'],
            'id': cardData['id'],
            'front': cardData['front'] ?? '',
            'back': cardData['back'] ?? '',
            'example_sentence': cardData['example_sentence'] ?? '',
            'deck_title': deckObj != null ? deckObj['title'] : 'Kelime Kartı',
          });
        }
      }

      if (mounted) {
        setState(() {
          _favoriteDecks = parsedDecks;
          _favoriteCards = parsedCards;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Favoriler yüklenirken hata: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Deck _mapJsonToDeck(Map<dynamic, dynamic> json, Map<int, String> categoryMap) {
    String diff = (json['difficulty_level'] ?? json['difficulty'] ?? 'beginner').toString().toLowerCase();
    String trDiff = 'Başlangıç';
    if (diff == 'intermediate' || diff == 'orta' || diff == 'Orta') {
      trDiff = 'Orta';
    } else if (diff == 'advanced' || diff == 'ileri' || diff == 'İleri') {
      trDiff = 'İleri';
    }

    String categoryName = 'Genel';
    if (json['category'] != null) {
      if (json['category'] is Map) {
        categoryName = json['category']['name']?.toString() ?? 'Genel';
      } else {
        final int? catId = int.tryParse(json['category'].toString());
        if (catId != null && categoryMap.containsKey(catId)) {
          categoryName = categoryMap[catId]!;
        } else {
          categoryName = json['category'].toString();
        }
      }
    }

    DateTime parsedDate = DateTime.now();
    if (json['created_at'] != null) {
      parsedDate = DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now();
    }

    int popScore = int.tryParse((json['popularity_score'] ?? 0).toString()) ?? 0;
    int cardCnt = json['card_count'] ?? (json['cards'] is List ? (json['cards'] as List).length : 0);

    return Deck(
      id: json['id'].toString(),
      title: json['title'] ?? 'İsimsiz Deste',
      description: json['description'] ?? 'Bu destenin açıklaması bulunmuyor.',
      cardCount: cardCnt,
      difficulty: trDiff,
      category: categoryName,
      isFavorite: true,
      isMine: json['is_owner'] ?? false,
      createdAt: parsedDate,
      popularityScore: popScore,
    );
  }

  Future<void> _removeFavoriteDeck(Deck deck) async {
    setState(() {
      _favoriteDecks.removeWhere((d) => d.id == deck.id);
    });
    await _activityService.toggleDeckFavorite(int.parse(deck.id), true);
  }

  Future<void> _removeFavoriteCard(Map<String, dynamic> card) async {
    setState(() {
      _favoriteCards.removeWhere((c) => c['id'] == card['id']);
    });
    if (card['fav_id'] != null) {
      await _activityService.deleteFavoriteCard(card['fav_id']);
    } else {
      await _activityService.toggleCardFavorite(card['id'], true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: loadFavorites,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 20.0, left: 20.0, right: 20.0, bottom: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Favorilerim",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Hızlı erişmek istediğin desteler ve zorlandığın kelimeler",
                style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade400),
              ),
              const SizedBox(height: 28),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 80.0),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _buildSectionHeader(
                  title: "Favori Desteler",
                  count: _favoriteDecks.length,
                  onSeeAll: _favoriteDecks.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AllFavoriteDecksScreen(
                                favoriteDecks: _favoriteDecks,
                                onRemoveDeck: _removeFavoriteDeck,
                              ),
                            ),
                          ).then((_) => loadFavorites());
                        },
                ),
                const SizedBox(height: 14),
                _favoriteDecks.isEmpty
                    ? _buildEmptyState(
                        icon: Icons.folder_special_outlined,
                        title: "Henüz favori desten yok",
                        subtitle: "Desteleri incelerken kalp ikonuna dokunarak buraya ekleyebilirsin.",
                      )
                    : SizedBox(
                        height: 165,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _favoriteDecks.length > 5 ? 5 : _favoriteDecks.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 14),
                          itemBuilder: (context, index) {
                            final deck = _favoriteDecks[index];
                            return _buildHorizontalDeckCard(deck);
                          },
                        ),
                      ),

                const SizedBox(height: 32),

                _buildSectionHeader(
                  title: "Favori Kartlar",
                  count: _favoriteCards.length,
                  onSeeAll: _favoriteCards.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AllFavoriteCardsScreen(
                                favoriteCards: _favoriteCards,
                                onRemoveCard: _removeFavoriteCard,
                              ),
                            ),
                          ).then((_) => loadFavorites());
                        },
                ),
                const SizedBox(height: 14),
                _favoriteCards.isEmpty
                    ? _buildEmptyState(
                        icon: Icons.style_outlined,
                        title: "Favori kelime kartın yok",
                        subtitle: "Deste detaylarında veya çalışırken önemli gördüğün kartları favorileyebilirsin.",
                      )
                    : GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _favoriteCards.length > 4 ? 4 : _favoriteCards.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.95,
                        ),
                        itemBuilder: (context, index) {
                          final card = _favoriteCards[index];
                          return _buildFavoriteWordCard(
                            card,
                            onUnfavorite: () => _removeFavoriteCard(card),
                          );
                        },
                      ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required int count,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "$count",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(50, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              "Tümünü Gör",
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHorizontalDeckCard(Deck deck) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DeckDetailScreen(deck: deck)),
        ).then((_) => loadFavorites());
      },
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    deck.category,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () => _removeFavoriteDeck(deck),
                  child: const Icon(Icons.favorite_rounded, color: Colors.redAccent, size: 20),
                ),
              ],
            ),
            const Spacer(),
            Text(
              deck.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.layers_outlined, size: 15, color: Colors.blueGrey.shade400),
                const SizedBox(width: 4),
                Text(
                  "${deck.cardCount} Kart",
                  style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade500),
                ),
                const SizedBox(width: 10),
                Icon(Icons.bar_chart_rounded, size: 15, color: Colors.blueGrey.shade400),
                const SizedBox(width: 4),
                Text(
                  deck.difficulty,
                  style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoriteWordCard(
    Map<String, dynamic> card, {
    required VoidCallback onUnfavorite,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  card['deck_title'] ?? 'Kelime',
                  style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: onUnfavorite,
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 18,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            card['front'] ?? '',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
          const SizedBox(height: 8),
          Text("Anlamı", style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade400)),
          const SizedBox(height: 2),
          Text(
            card['back'] ?? '',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade400, height: 1.4),
          ),
        ],
      ),
    );
  }
}
// TÜM FAVORİ DESTELER SAYFASI
class AllFavoriteDecksScreen extends StatefulWidget {
  final List<Deck> favoriteDecks;
  final Function(Deck) onRemoveDeck;

  const AllFavoriteDecksScreen({
    super.key,
    required this.favoriteDecks,
    required this.onRemoveDeck,
  });

  @override
  State<AllFavoriteDecksScreen> createState() => _AllFavoriteDecksScreenState();
}

class _AllFavoriteDecksScreenState extends State<AllFavoriteDecksScreen> {
  late List<Deck> _decks;

  @override
  void initState() {
    super.initState();
    _decks = List.from(widget.favoriteDecks);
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
        title: const Text(
          "Favori Destelerim",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: _decks.isEmpty
          ? const Center(child: Text("Favori deste kalmadı."))
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _decks.length,
              itemBuilder: (context, index) {
                final deck = _decks[index];
                return _buildDeckCard(deck, index);
              },
            ),
    );
  }

  Widget _buildDeckCard(Deck deck, int index) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => DeckDetailScreen(deck: deck)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    deck.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    widget.onRemoveDeck(deck);
                    setState(() {
                      _decks.removeAt(index);
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.only(left: 8.0, bottom: 4.0),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: Colors.redAccent,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              deck.category,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade400),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    _buildInfoChip(Icons.style, "${deck.cardCount} Kart", Colors.blue.shade50, Colors.blue.shade700),
                    const SizedBox(width: 8),
                    _buildInfoChip(Icons.bar_chart, deck.difficulty, Colors.orange.shade50, Colors.orange.shade700),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("İncele", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                    ],
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TÜM FAVORİ KARTLAR SAYFASI (Çalış ve Ceyda'nın Quiz Ekranı Entegre)
// ============================================================================
class AllFavoriteCardsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> favoriteCards;
  final Function(Map<String, dynamic>) onRemoveCard;

  const AllFavoriteCardsScreen({
    super.key,
    required this.favoriteCards,
    required this.onRemoveCard,
  });

  @override
  State<AllFavoriteCardsScreen> createState() => _AllFavoriteCardsScreenState();
}

class _AllFavoriteCardsScreenState extends State<AllFavoriteCardsScreen> {
  late List<Map<String, dynamic>> _cards;

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.favoriteCards);
  }

  void _startStudyingFavorites() {
    if (_cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Çalışılacak favori kart bulunmuyor.")),
      );
      return;
    }

    final List<Map<String, dynamic>> formattedCards = _cards.map((c) => {
      "id": c['id'],
      "front": c['front'] ?? "",
      "back": c['back'] ?? "",
      "exFront": c['example_sentence'] ?? "",
      "exBack": "",
      "isFavorite": true,
    }).toList();

    final dummyFavoriteDeck = Deck(
      id: "favorite_deck_virtual",
      title: "Favori Kelimelerim",
      description: "Favoriye eklediğin tüm kelimeler",
      cardCount: formattedCards.length,
      difficulty: "Özel",
      category: "Favoriler",
      isFavorite: true,
      isMine: true,
      createdAt: DateTime.now(),
      popularityScore: 0,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudyScreen(
          deck: dummyFavoriteDeck,
          initialCards: formattedCards,
        ),
      ),
    );
  }

  void _startQuizFavorites() {
    if (_cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Quiz için favori kart bulunmuyor.")),
      );
      return;
    }

    final List<Map<String, dynamic>> formattedCards = _cards.map((c) => {
      "id": c['id'],
      "front": c['front'] ?? "",
      "back": c['back'] ?? "",
      "exFront": c['example_sentence'] ?? "",
      "is_favorited": true,
    }).toList();

    final dummyFavoriteDeck = Deck(
      id: "favorite_deck_virtual",
      title: "Favori Kelimelerim",
      description: "Favoriye eklediğin tüm kelimeler",
      cardCount: formattedCards.length,
      difficulty: "Özel",
      category: "Favoriler",
      isFavorite: true,
      isMine: true,
      createdAt: DateTime.now(),
      popularityScore: 0,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizScreen(
          deck: dummyFavoriteDeck,
          initialCards: formattedCards,
        ),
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
        title: const Text(
          "Favori Kartlarım",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: _cards.isEmpty
          ? const Center(child: Text("Favori kart kalmadı."))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _startStudyingFavorites,
                          icon: const Icon(Icons.style_rounded, size: 18, color: Colors.white),
                          label: const Text(
                            "Kartlarla Çalış",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _startQuizFavorites,
                          icon: Icon(Icons.quiz_rounded, size: 18, color: AppTheme.primaryColor),
                          label: Text(
                            "Quiz Yap",
                            style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.4)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _cards.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.95,
                    ),
                    itemBuilder: (context, index) {
                      final card = _cards[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    card['deck_title'] ?? 'Kelime',
                                    style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    widget.onRemoveCard(card);
                                    setState(() {
                                      _cards.removeAt(index);
                                    });
                                  },
                                  child: const Icon(Icons.favorite_rounded, size: 18, color: Colors.redAccent),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              card['front'] ?? '',
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
                            const SizedBox(height: 8),
                            Text("Anlamı", style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade400)),
                            const SizedBox(height: 2),
                            Text(
                              card['back'] ?? '',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}