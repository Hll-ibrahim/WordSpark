import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import 'learn_screen.dart'; 
import 'deck_cards_screen.dart';
import 'create_card_screen.dart';
import 'study_screen.dart';
import 'quiz_screen.dart'; 

class DeckDetailScreen extends StatefulWidget {
  final Deck deck;

  const DeckDetailScreen({super.key, required this.deck});

  @override
  State<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends State<DeckDetailScreen> {
  List<dynamic> _deckCards = [];
  bool _isLoadingCards = true;

  @override
  void initState() {
    super.initState();
    _fetchDeckCards();
  }

  Future<void> _fetchDeckCards() async {
    try {
      final cards = await CardService().getCards(deckId: int.parse(widget.deck.id));
      if (mounted) {
        setState(() {
          _deckCards = cards ?? [];
          _isLoadingCards = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingCards = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool hasDescription = widget.deck.description.trim().isNotEmpty && 
                          widget.deck.description != 'Bu destenin açıklaması bulunmuyor.';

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
          "WordSpark",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık
            Text(
              widget.deck.title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),
            
            // Alt Bilgi
            Text(
              "${widget.deck.difficulty} Seviye • ${_deckCards.length} Kart • Oluşturan: ${widget.deck.isMine ? 'Sen' : 'Topluluk'}",
              style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 14),
            ),
            const SizedBox(height: 20), 

            // --- AÇIKLAMA VARSA GÖSTER, YOKSA HİÇ YER KAPLAMA ---
            if (hasDescription) ...[
              Text(
                widget.deck.description,
                style: TextStyle(fontSize: 15, height: 1.5, color: Colors.blueGrey.shade700),
              ),
              const SizedBox(height: 20), 
            ],

            // İstatistik Kartları
            GridView.count(
              padding: EdgeInsets.zero, 
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                _buildStatCard(Icons.layers, "Toplam Kart", "${_deckCards.length}"),
                _buildStatCard(Icons.bar_chart, "Zorluk Seviyesi", widget.deck.difficulty),
                _buildStatCard(Icons.access_time, "Tahmini Süre", "${(_deckCards.length * 0.1).toInt()} dk"),
                _buildStatCard(Icons.menu_book, "Kategori", widget.deck.category),
              ],
            ),
            const SizedBox(height: 24),

            // Aksiyon Butonları
            SizedBox(
              width: double.infinity,
              child: _buildActionButton(
                "Quiz Başlat", 
                isPrimary: true,
                height: 56,
                fontSize: 15,
                icon: Icons.quiz_rounded,
                onPressed: () {
                  // QUİZ SAYFASINA YÖNLENDİRME EKLENDİ
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => QuizScreen(deck: widget.deck),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    "Öğren",
                    fontSize: 13,
                    height: 50,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StudyScreen(deck: widget.deck),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton(
                    "Favori", 
                    fontSize: 13,
                    height: 50,
                  ),
                ),
                if (widget.deck.isMine) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildActionButton(
                      "Kart Ekle", 
                      fontSize: 13,
                      height: 50,
                      onPressed: () async {
                        final added = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CreateCardScreen(deckId: widget.deck.id),
                          ),
                        );
                        if (added == true) {
                          _fetchDeckCards();
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),

            // Kart Önizlemesi Alanı Başlığı
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Kart Önizlemesi",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DeckCardsScreen(deck: widget.deck),
                      ),
                    ).then((_) => _fetchDeckCards());
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(50, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    "Tümünü Gör",
                    style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- DİNAMİK KART LİSTESİ (Önizleme) ---
            _isLoadingCards
                ? const Center(child: CircularProgressIndicator())
                : _deckCards.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(20),
                        alignment: Alignment.center,
                        child: Text("Bu destede henüz kart yok.", style: TextStyle(color: Colors.grey.shade600)),
                      )
                    : GridView.builder(
                        padding: EdgeInsets.zero, 
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _deckCards.length > 4 ? 4 : _deckCards.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, 
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.95,
                        ),
                        itemBuilder: (context, index) {
                          final card = _deckCards[index];
                          return _buildPreviewCard(
                            "Kart ${index + 1}",
                            card['front'] ?? '',
                            card['back'] ?? '',
                            isFavorite: card['is_favorited'] ?? false,
                          );
                        },
                      ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String text, {
    bool isPrimary = false, 
    IconData? icon, 
    Color? baseIconColor,
    double height = 50,
    double fontSize = 13,
    VoidCallback? onPressed, 
  }) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isPrimary ? AppTheme.primaryColor : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isPrimary ? null : Border.all(color: Colors.grey.shade300),
        boxShadow: isPrimary
            ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed ?? () {}, 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: isPrimary ? Colors.white : baseIconColor,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isPrimary ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewCard(String label, String frontWord, String backWord, {bool isFavorite = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), 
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400)),
              Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                size: 18,
                color: isFavorite ? Colors.redAccent : Colors.grey.shade400,
              ),
            ],
          ),
          const Spacer(),
          Text(
            frontWord,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
          const SizedBox(height: 8),
          Text("Arkası", style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade400)),
          const SizedBox(height: 2),
          Text(
            backWord,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
        ],
      ),
    );
  }
}