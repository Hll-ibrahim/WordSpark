// lib/screens/my_decks_screen.dart
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import 'create_deck_screen.dart';
import 'deck_detail_screen.dart';
import 'learn_screen.dart';

class MyDecksScreen extends StatefulWidget {
  const MyDecksScreen({super.key});

  @override
  State<MyDecksScreen> createState() => _MyDecksScreenState();
}

class _MyDecksScreenState extends State<MyDecksScreen> {
  List<dynamic> _myDecks = []; 
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMyDecks(); 
  }
Future<void> _fetchMyDecks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final List<dynamic>? decks = await CardService().getDecks();
      if (mounted) {
        setState(() {
          // API'den gelen listeden SADECE is_owner == true olanları (senin destelerini) alıyoruz
          _myDecks = (decks ?? []).where((d) => d['is_owner'] == true).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColorLight,
      appBar: AppBar(
        title: const Text(
          'Benim Destelerim',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: _myDecks.isNotEmpty
            ? [
                TextButton.icon(
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const CreateDeckScreen()),
                    );
                    if (result == true) {
                      _fetchMyDecks();
                    }
                  },
                  icon: const Icon(Icons.add, color: AppTheme.primaryColor, size: 20),
                  label: const Text(
                    'Deste Ekle',
                    style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                const SizedBox(width: 8),
              ]
            : [],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _myDecks.isEmpty
              ? _buildEmptyState()
              : _buildDecksList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 200,
              width: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(width: 160, height: 160, decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.06), shape: BoxShape.circle)),
                  Transform.rotate(angle: -0.18, child: Container(width: 90, height: 130, decoration: BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primaryColor.withOpacity(0.3), AppTheme.primaryColor.withOpacity(0.15)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)))),
                  Transform.rotate(angle: 0.12, child: Container(width: 95, height: 135, decoration: BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primaryColor.withOpacity(0.5), AppTheme.primaryColor.withOpacity(0.25)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)))),
                  Transform.rotate(
                    angle: -0.04,
                    child: Container(
                      width: 100, height: 140,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.primaryColor, Color(0xFF818CF8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.35), blurRadius: 15, offset: const Offset(0, 8))],
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.style_rounded, size: 42, color: Colors.white),
                            SizedBox(height: 12),
                            SizedBox(width: 44, child: LinearProgressIndicator(value: 0.4, backgroundColor: Colors.white24, color: Colors.white, minHeight: 4, borderRadius: BorderRadius.all(Radius.circular(10))))
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(top: 24, left: 24, child: Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 24)),
                  const Positioned(bottom: 32, right: 28, child: Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 16)),
                  Positioned(top: 36, right: 32, child: Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor.withOpacity(0.5), size: 28)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Henüz Deste Oluşturmadın', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textColorLight, letterSpacing: -0.5), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0), child: Text('Kendi kelime kartlarını hazırlayarak öğrenmeye hemen başla.', style: TextStyle(fontSize: 15, color: AppTheme.textColorLight.withOpacity(0.65), height: 1.4), textAlign: TextAlign.center)),
            const SizedBox(height: 36),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateDeckScreen()));
                if (result == true) {
                  _fetchMyDecks(); 
                }
              },
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
              label: const Text('İlk Desteni Oluştur', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, elevation: 6, shadowColor: AppTheme.primaryColor.withOpacity(0.4), padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
            ),
          ],
        ),
      ),
    );
  }

  // --- LİSTELEME ---
  Widget _buildDecksList() {
    return RefreshIndicator(
      onRefresh: _fetchMyDecks,
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
        itemCount: _myDecks.length,
        itemBuilder: (context, index) {
          final deck = _myDecks[index];
          return _buildDeckCard(deck);
        },
      ),
    );
  }

  // --- BİREBİR LEARN SCREEN KART TASARIMI ---
 Widget _buildDeckCard(dynamic deck) {
    final int deckId = deck['id'] ?? 0;
    final String title = deck['title'] ?? 'Bilinmeyen Deste';
    final int cardCount = deck['card_count'] ?? 0;
    final String difficulty = deck['difficulty_level'] ?? 'beginner';
    final bool isFavorited = deck['is_favorited'] ?? false;
    
    String categoryName = 'Genel';
    if (deck['category'] != null) {
      if (deck['category'] is Map) {
        categoryName = deck['category']['name'] ?? 'Genel';
      } else {
        categoryName = deck['category'].toString();
      }
    }

    String displayDiff = 'Başlangıç';
    if (difficulty == 'intermediate' || difficulty == 'orta' || difficulty == 'Orta') {
      displayDiff = 'Orta';
    } else if (difficulty == 'advanced' || difficulty == 'ileri' || difficulty == 'İleri') {
      displayDiff = 'İleri';
    }

    // YOLU BAĞLIYORUZ: Tıklandığında LearnScreen'deki gibi Deck modeli oluşturup DeckDetailScreen'e yolluyoruz
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DeckDetailScreen(
              deck: Deck(
                id: deckId.toString(),
                title: title,
                cardCount: cardCount,
                difficulty: displayDiff,
                category: categoryName,
                isFavorite: isFavorited,
                isMine: deck['is_owner'] ?? true,
                createdAt: DateTime.now(),
                popularityScore: 0,
              ),
            ),
          ),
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
              color: Colors.black.withValues(alpha: 0.03),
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
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                ),
                GestureDetector(
                  onTap: () async {
                    final result = await CardService().favoriteDeck(deckId);
                    if (result != null) {
                      _fetchMyDecks();
                    }
                  },
                  child: Icon(
                    isFavorited ? Icons.favorite : Icons.favorite_border,
                    color: isFavorited ? Colors.redAccent : Colors.grey.shade400,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoChip(Icons.style, "$cardCount Kart", Colors.blue.shade50, Colors.blue.shade700),
                const SizedBox(width: 8),
                _buildInfoChip(Icons.bar_chart, displayDiff, Colors.orange.shade50, Colors.orange.shade700),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  categoryName,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade300),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor, 
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  ),
                  child: const Row(
                    children: [
                      Text("İncele", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                    ],
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  // --- BİREBİR LEARN SCREEN CHIP TASARIMI ---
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