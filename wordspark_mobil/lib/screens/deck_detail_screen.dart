import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'learn_screen.dart'; 
import 'deck_cards_screen.dart';
import 'study_screen.dart';

class DeckDetailScreen extends StatelessWidget {
  final Deck deck;

  const DeckDetailScreen({super.key, required this.deck});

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
              deck.title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),
            
            // Alt Bilgi
            Text(
              "${deck.difficulty} Seviye • ${deck.cardCount} Kart • Oluşturan: ${deck.isMine ? 'Sen' : 'Topluluk'}",
              style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Açıklama Metni
            Text(
              "Bu deste, günlük hayatta sık kullanılan İngilizce kelimeleri öğrenmenize yardımcı olur. Kartları çalışabilir ve ardından quiz ile kendinizi test edebilirsiniz.",
              style: TextStyle(fontSize: 15, height: 1.5, color: Colors.blueGrey.shade700),
            ),
            const SizedBox(height: 24),

            // İstatistik Kartları
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: [
                _buildStatCard(Icons.layers, "Toplam Kart", "${deck.cardCount}"),
                _buildStatCard(Icons.bar_chart, "Zorluk Seviyesi", deck.difficulty),
                _buildStatCard(Icons.access_time, "Tahmini Süre", "${(deck.cardCount * 0.1).toInt()} dk"),
                _buildStatCard(Icons.menu_book, "Kategori", deck.category),
              ],
            ),
            const SizedBox(height: 24),

            // Aksiyon Butonları 
            SizedBox(
              width: double.infinity,
              child: _buildActionButton(
                "Quiz Başlat", 
                isPrimary: true,
                height: 60,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    "Öğrenmeye Başla",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StudyScreen(deck: deck),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    "Favorilere Ekle", 
                    icon: deck.isFavorite ? Icons.favorite : Icons.favorite_border,
                    baseIconColor: deck.isFavorite ? Colors.redAccent : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 36),

            // Kart Önizlemesi Alanı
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
                        builder: (context) => DeckCardsScreen(deck: deck),
                      ),
                    );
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

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.95, 
              children: [
                _buildPreviewCard("Kart 1", "Apple", "Elma", isFavorite: true),
                _buildPreviewCard("Kart 2", "School", "Okul", isFavorite: false),
                _buildPreviewCard("Kart 3", "Book", "Kitap", isFavorite: false),
                _buildPreviewCard("Kart 4", "Pencil", "Kalem", isFavorite: true),
              ],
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
    double height = 54,
    double fontSize = 13,
    VoidCallback? onTap,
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
          onTap: onTap ?? () {},
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: isPrimary ? Colors.white : baseIconColor,
                ),
                const SizedBox(width: 6),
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
          // Kart Başlığı ve Kalp İkonu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400)),
              InkWell(
                onTap: () {}, 
                child: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: isFavorite ? Colors.redAccent : Colors.grey.shade400,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Ön Yüz (İngilizce Kelime)
          Text(
            frontWord,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          // Ortadaki Ayırıcı Çizgi
          Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
          const SizedBox(height: 8),
          // Arka Yüz (Arkası ve Türkçe Kelime)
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