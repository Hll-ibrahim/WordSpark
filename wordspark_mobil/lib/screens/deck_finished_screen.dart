import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'learn_screen.dart';
import 'study_screen.dart'; 

class DeckFinishedScreen extends StatelessWidget {
  final Deck deck;
  final List<Map<String, dynamic>> knownCards;
  final List<Map<String, dynamic>> unknownCards;

  const DeckFinishedScreen({
    super.key,
    required this.deck,
    required this.knownCards,
    required this.unknownCards,
  });

  // Alt kısımdan yukarı doğru kayarak açılan Tümünü Gör menüsü (BottomSheet)
  void _showCardsBottomSheet(BuildContext context, String title, List<Map<String, dynamic>> cards) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7, 
          padding: const EdgeInsets.only(top: 24, left: 24, right: 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10))),
              ),
              const SizedBox(height: 24),
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: cards.length,
                  separatorBuilder: (context, index) => Divider(color: Colors.grey.shade200, height: 1),
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      title: Text(card["front"], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B))),
                      subtitle: Text(card["back"], style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 15)),
                      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final int knownCount = knownCards.length;
    final int unknownCount = unknownCards.length;
    final int total = knownCount + unknownCount;
    final double successRate = total == 0 ? 0 : (knownCount / total) * 100;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () {
            Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/deck_detail'); 
            Navigator.pop(context);
          },
        ),
        title: const Text(
          "Deste Bitti",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Başarı Alanı
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryColor.withValues(alpha: 0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 48),
                  ),
                  const SizedBox(height: 16),
                  const Text("Harika İş Çıkardın!", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    "Bu destedeki kartların %${successRate.toInt()}'ini doğru bildin.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem(Icons.check_circle_outline, "$knownCount", "Bildiğin", Colors.greenAccent),
                      Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.3)), 
                      _buildStatItem(Icons.cancel_outlined, "$unknownCount", "Bilmediğin", Colors.redAccent),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),

            // Bildiğin Kartlar Listesi
            if (knownCount > 0)
              _buildHorizontalListSection(
                context: context,
                title: "Bildiğin Kartlar",
                cards: knownCards,
                dotColor: Colors.green.shade500,
              ),

            const SizedBox(height: 24),

            // Bilmediğin Kartlar Listesi
            if (unknownCount > 0)
              _buildHorizontalListSection(
                context: context,
                title: "Bilmediğin Kartlar",
                cards: unknownCards,
                dotColor: Colors.red.shade500,
              ),

            const SizedBox(height: 40),

            // Alt Butonlar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  // SADECE Bilmediğin kartlar varsa bu buton çıkar
                  if (unknownCount > 0)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          // BİLMEDİKLERİMİ TEKRAR ÖĞREN YÖNLENDİRMESİ
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StudyScreen(
                                deck: deck,
                                initialCards: unknownCards, // Sadece bilmediklerimizi yolluyoruz!
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.refresh_rounded, color: Colors.white),
                            SizedBox(width: 8),
                            Text("Bilmediklerimi Tekrar Öğren", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 12),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300, width: 2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text("Deste Detayına Dön", style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color iconColor) {
    return Column(
      children: [
        Icon(icon, color: iconColor, size: 28),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
      ],
    );
  }

  Widget _buildHorizontalListSection({
    required BuildContext context, 
    required String title, 
    required List<Map<String, dynamic>> cards, 
    required Color dotColor
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  const SizedBox(width: 8),
                  Text("(${cards.length})", style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade400, fontWeight: FontWeight.w600)),
                ],
              ),
              // TÜMÜNÜ GÖR BUTONU BURADA ÇALIŞIYOR
              TextButton(
                onPressed: () => _showCardsBottomSheet(context, title, cards),
                child: Text("Tümünü Gör", style: TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: cards.length,
            itemBuilder: (context, index) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))
                  ],
                ),
                child: Text(
                  cards[index]["front"],
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}