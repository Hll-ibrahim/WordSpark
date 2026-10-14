import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/activity_service.dart';
import 'learn_screen.dart';
import 'quiz_screen.dart';

class QuizResultScreen extends StatefulWidget {
  final Deck deck;
  final int correctCount;
  final int wrongCount;
  final List<Map<String, dynamic>> wrongCards;

  const QuizResultScreen({
    super.key,
    required this.deck,
    required this.correctCount,
    required this.wrongCount,
    required this.wrongCards,
  });

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  final ActivityService _activityService = ActivityService();
  int _previousScore = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _syncWithDjangoDatabase();
  }

  Future<void> _syncWithDjangoDatabase() async {
    try {
      int deckIdInt = int.parse(widget.deck.id);

      // 1. Önce Django'dan bu deste için daha önce bir kayıt var mı diye tüm listeyi çekip ID'yi bulalım
      final allProgressList = await _activityService.getDeckProgress();
      int? existingProgressId;
      int oldScore = 0;

      if (allProgressList != null) {
        for (var item in allProgressList) {
          var rawDeck = item["deck"] ?? item["deck_id"];
          int? itemDeckId;
          
          if (rawDeck is Map) {
            itemDeckId = rawDeck["id"];
          } else if (rawDeck != null) {
            itemDeckId = int.tryParse(rawDeck.toString());
          }

          if (itemDeckId == deckIdInt) {
            existingProgressId = item["id"];
            oldScore = item["score"] ?? item["correct_count"] ?? item["correct"] ?? 0;
            break;
          }
        }
      }

      setState(() {
        _previousScore = oldScore;
      });

      // 2. Eğer ID'yi bulduysak PUT (güncelleme) atalım, bulamadıysak POST atalım
      if (existingProgressId != null) {
        await _activityService.updateDeckProgress(existingProgressId, {
          "deck": deckIdInt,
          "score": widget.correctCount,
          "correct_count": widget.correctCount,
          "wrong_count": widget.wrongCount,
        });
      } else {
        await _activityService.createDeckProgress({
          "deck": deckIdInt,
          "score": widget.correctCount,
          "correct_count": widget.correctCount,
          "wrong_count": widget.wrongCount,
        });
      }
    } catch (e) {
      print("Django ilerleme senkronizasyon hatasi: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int total = widget.correctCount + widget.wrongCount;
    final int successRate = total == 0 ? 0 : ((widget.correctCount / total) * 100).round();

    final int scoreDiff = widget.correctCount - _previousScore;
    String gelisimText = "Sabit";
    Color gelisimColor = Colors.orange.shade700;

    if (scoreDiff > 0) {
      gelisimText = "Gelistirilmis";
      gelisimColor = Colors.green.shade700;
    } else if (scoreDiff < 0) {
      gelisimText = "Gerileme";
      gelisimColor = Colors.red.shade700;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Quiz Tamamlandi! 🎉",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.82)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.amberAccent,
                            size: 56,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.deck.title,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "${widget.correctCount} / $total",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          successRate >= 80
                              ? "Harika iş! Ogrendigin kelimeleri basariyla hatirladin."
                              : successRate >= 50
                                  ? "Iyi gidiyorsun! Biraz daha pratikle mukemmellesecek."
                                  : "Pes etmek yok! Kelimeleri tekrar calisip yeniden dene.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.95),
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  GridView.count(
                    padding: EdgeInsets.zero,
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.55,
                    children: [
                      _buildStatTile(
                        title: "Yanlis",
                        value: "${widget.wrongCount}",
                        subtitle: "${widget.correctCount} Dogru",
                        icon: Icons.cancel_rounded,
                        iconColor: Colors.redAccent,
                        bgColor: Colors.red.shade50,
                      ),
                      _buildStatTile(
                        title: "Basari Seviyesi",
                        value: "%$successRate",
                        subtitle: successRate >= 70 ? "Cok Iyi" : "Gelistirilmeli",
                        icon: Icons.trending_up_rounded,
                        iconColor: AppTheme.primaryColor,
                        bgColor: AppTheme.primaryColor.withOpacity(0.1),
                      ),
                      _buildStatTile(
                        title: "Gecmis Quiz Puani",
                        value: "$_previousScore/$total",
                        subtitle: "Onceki Deneme",
                        icon: Icons.history_rounded,
                        iconColor: Colors.orange.shade700,
                        bgColor: Colors.orange.shade50,
                      ),
                      _buildStatTile(
                        title: "Gelisim",
                        value: gelisimText,
                        subtitle: scoreDiff > 0 ? "+$scoreDiff Puan Artis" : (scoreDiff < 0 ? "$scoreDiff Puan" : "Degismedi"),
                        icon: Icons.workspace_premium_rounded,
                        iconColor: gelisimColor,
                        bgColor: gelisimColor.withOpacity(0.1),
                        valueColor: gelisimColor,
                      ),
                    ],
                  ),

                  if (widget.wrongCards.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const Text(
                      "Hatali Cevaplanan Kelimeler",
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 12),
                    ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.wrongCards.length,
                      itemBuilder: (context, index) {
                        final item = widget.wrongCards[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.red.shade100),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 18),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item["front"] ?? "",
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Dogrusu: ${item["back"] ?? ""}",
                                      style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (widget.wrongCards.isNotEmpty) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QuizScreen(
                                deck: widget.deck,
                                initialCards: widget.wrongCards,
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
                            Icon(Icons.replay_circle_filled_rounded, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              "Yanlışları Tekrar Çöz",
                              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => QuizScreen(deck: widget.deck),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.wrongCards.isEmpty ? AppTheme.primaryColor : Colors.white,
                        foregroundColor: widget.wrongCards.isEmpty ? Colors.white : AppTheme.primaryColor,
                        side: widget.wrongCards.isEmpty ? BorderSide.none : BorderSide(color: AppTheme.primaryColor, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            color: widget.wrongCards.isEmpty ? Colors.white : AppTheme.primaryColor,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            "Tekrar Çöz",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        "Deste Detayina Don",
                        style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _buildStatTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: valueColor ?? const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400),
              ),
            ],
          ),
        ],
      ),
    );
  }
}