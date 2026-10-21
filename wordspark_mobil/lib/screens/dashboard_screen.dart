import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import 'profile_screen.dart'; 
import 'deck_detail_screen.dart';
import 'learn_screen.dart'; 
import 'deck_cards_screen.dart';
import 'study_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
                      
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>?> _dashboardData;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _fetchData() {
    _dashboardData = CardService().getDashboard();
  }

  Future<void> _onRefresh() async {
    setState(() {
      _fetchData();
    });
  }

  Deck _mapToDeck(Map<String, dynamic> deckMap) {
    String categoryName = 'Genel';
    if (deckMap['category'] != null) {
      if (deckMap['category'] is Map) {
        categoryName = deckMap['category']['name'] ?? 'Genel';
      } else {
        categoryName = deckMap['category'].toString();
      }
    }

    String difficulty = deckMap['difficulty_level'] ?? 'beginner';
    String displayDiff = 'Başlangıç';
    if (difficulty == 'intermediate' || difficulty == 'orta' || difficulty == 'Orta') {
      displayDiff = 'Orta';
    } else if (difficulty == 'advanced' || difficulty == 'ileri' || difficulty == 'İleri') {
      displayDiff = 'İleri';
    }

    return Deck(
      id: (deckMap['id'] ?? 0).toString(),
      title: deckMap['title'] ?? 'İsimsiz Deste',
      description: deckMap['description'] ?? 'Bu destenin açıklaması bulunmuyor.',
      cardCount: deckMap['card_count'] ?? 0,
      difficulty: displayDiff,
      category: categoryName,
      isFavorite: deckMap['is_favorited'] ?? false,
      isMine: deckMap['is_owner'] ?? false,
      createdAt: deckMap['created_at'] != null ? DateTime.parse(deckMap['created_at']) : DateTime.now(),
      popularityScore: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppTheme.primaryColor,
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _dashboardData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Veriler yüklenirken bir hata oluştu.\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          final data = snapshot.data ?? {};
          final userMap = data['user'];
          
          String displayName = 'Kullanıcı';
          String? profileImageUrl;

          if (userMap is Map) {
            if (userMap['first_name'] != null && userMap['first_name'].toString().trim().isNotEmpty) {
              displayName = userMap['first_name'];
            } else if (userMap['username'] != null && userMap['username'].toString().trim().isNotEmpty) {
              displayName = userMap['username'];
            }
            profileImageUrl = userMap['profile_image'];
          }

          final stats = data['statistics'] ?? {};
          final continueLearning = data['continue_learning'];
          
          final popularDecks = (data['popular_decks'] as List? ?? []).take(5).toList();
          final recentDecks = (data['recent_decks'] as List? ?? popularDecks).take(3).toList();

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 20.0, left: 20.0, right: 20.0, bottom: 80.0), 
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Merhaba, $displayName 👋',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Öğrenmeye kaldığın yerden devam et.',
                            style: TextStyle(fontSize: 14, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ProfileScreen()),
                        ).then((_) {
                          _onRefresh();
                        });
                      },
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
                        backgroundImage: profileImageUrl != null && profileImageUrl.toString().trim().isNotEmpty
                            ? NetworkImage(
                                profileImageUrl.toString().startsWith('http') 
                                    ? '$profileImageUrl?v=${DateTime.now().millisecondsSinceEpoch}' 
                                    : 'http://127.0.0.1:8000$profileImageUrl?v=${DateTime.now().millisecondsSinceEpoch}'
                              )
                            : null,
                        child: profileImageUrl == null || profileImageUrl.toString().trim().isEmpty
                            ? const Icon(Icons.person, color: AppTheme.primaryColor, size: 28)
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                
                // --- İSTATİSTİKLER ---
                Row(
                  children: [
                    _buildStatCard(stats['completed_decks']?.toString() ?? '0', 'Tamamlanan\nDesteler'),
                    const SizedBox(width: 12),
                    _buildStatCard(stats['learned_cards']?.toString() ?? '0', 'Öğrenilen\nKartlar'),
                    const SizedBox(width: 12),
                    _buildStatCard('${stats['average_quiz_success'] ?? 0}%', 'Ortalama\nBaşarı'),
                  ],
                ),
                const SizedBox(height: 32),
                
                // --- KALDIĞIN YERDEN DEVAM ET ---
                if (continueLearning != null) ...[
                  _buildSectionTitle('Kaldığın Yerden Devam Et', null),
                  _buildContinueLearningCard(continueLearning),
                  const SizedBox(height: 32),
                ],

                // --- SON ÇALIŞILAN DESTELER  ---
                _buildSectionTitle('Son Çalışılan Desteler', 'Tümünü Gör ➔'),
                recentDecks.isEmpty
                    ? _buildEmptyState('Henüz çalıştığın bir deste bulunmuyor.')
                    : Column(
                        children: recentDecks.map((deckMap) {
                          Deck deckObj = _mapToDeck(deckMap);
                          return _buildCompactDeckCard(deckObj);
                        }).toList(),
                      ),
                const SizedBox(height: 32),

                // --- POPÜLER DESTELER (5 Adet) ---
                if (popularDecks.isNotEmpty) ...[
                  _buildSectionTitle('Popüler Desteler', null),
                  SizedBox(
                    height: 135, 
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: popularDecks.length,
                      itemBuilder: (context, index) {
                        Deck deckObj = _mapToDeck(popularDecks[index]);
                        return _buildPopularDeckCard(deckObj);
                      },
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade400)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String? actionText) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900)),
          if (actionText != null)
            Text(actionText, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
    );
  }
Widget _buildContinueLearningCard(Map<String, dynamic> data) {
    final title = data['title'] ?? 'Deste';
    final progress = (data['completion_percentage'] ?? 0).toDouble();
    final deckId = data['id'];
    
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        if (deckId != null) {
          // Dashboard verilerinden hızlıca bir Deck nesnesi türetiyoruz
        final currentDeck = Deck(
            id: deckId.toString(), 
            title: title,
            difficulty: data['difficulty_level'] ?? 'Bilinmiyor',
            description: 'Kaldığın yerden devam et.', 
            category: 'Genel', 
            isMine: true, 
            isFavorite: false,
            createdAt: DateTime.now(),
            cardCount: data['total_cards'] ?? 0,
            popularityScore: 0, 
          );

          // Doğrudan çalışma ekranına yönlendiriyoruz
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudyScreen(deck: currentDeck),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColorLight, 
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress > 0 ? progress / 100 : 0,
              backgroundColor: Colors.grey.shade200,
              color: Colors.black87,
              minHeight: 6,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('%${progress.toInt()} Tamamlandı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade700)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(20)),
                  child: const Text('Devam Et ➔', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCompactDeckCard(Deck deck) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => DeckDetailScreen(deck: deck))).then((_) => _onRefresh());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.style, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deck.title, 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${deck.cardCount} Kart • ${deck.difficulty}", 
                    style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade400),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularDeckCard(Deck deck) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => DeckDetailScreen(deck: deck))).then((_) => _onRefresh());
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 16, bottom: 8), 
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.trending_up_rounded, color: AppTheme.primaryColor, size: 20),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Text("${deck.cardCount} Kart", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade600)),
                )
              ],
            ),
            const Spacer(),
            Text(
              deck.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              deck.category,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade400),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}