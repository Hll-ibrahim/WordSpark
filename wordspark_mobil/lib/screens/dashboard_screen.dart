import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import 'profile_screen.dart'; 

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
          final popularDecks = data['popular_decks'] as List? ?? [];
          final recentActivities = data['recent_activities'] as List? ?? [];

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 60.0, left: 20.0, right: 20.0, bottom: 20.0), // SafeArea olmadan düzgün durması için üstten boşluk verdik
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
                    _buildStatCard('${stats['average_quiz_success'] ?? 0}%', 'Ortalama\nQuiz Başarısı'),
                  ],
                ),
                const SizedBox(height: 24),
                
                // --- KALDIĞIN YERDEN DEVAM ET ---
                if (continueLearning != null) ...[
                  _buildSectionTitle('Kaldığın Yerden Devam Et', null),
                  _buildContinueLearningCard(continueLearning),
                  const SizedBox(height: 24),
                ],
                
                // --- POPÜLER DESTELER ---
                _buildSectionTitle('Popüler Desteler', 'Tümünü Gör ➔'),
                popularDecks.isEmpty
                    ? _buildEmptyState('Henüz popüler bir deste bulunmuyor.')
                    : Column(
                        children: popularDecks.map((deck) => _buildDeckCard(deck)).toList(),
                      ),
                const SizedBox(height: 24),
                
                // --- SON AKTİVİTELER ---
                _buildSectionTitle('Son Aktiviteler', null),
                recentActivities.isEmpty
                    ? _buildEmptyState('Henüz bir aktiviteniz yok.')
                    : Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.cardColorLight,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: recentActivities.map((act) => _buildActivityItem(act)).toList(),
                        ),
                      ),
                const SizedBox(height: 80),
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
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardColorLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String? actionText) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
          if (actionText != null)
            Text(actionText, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.cardColorLight, borderRadius: BorderRadius.circular(16)),
      child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 14)),
    );
  }

  Widget _buildContinueLearningCard(Map<String, dynamic> data) {
    final title = data['title'] ?? 'Deste';
    final progress = (data['completion_percentage'] ?? 0).toDouble();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.cardColorLight, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress / 100,
            backgroundColor: Colors.grey.shade200,
            color: Colors.black87,
            minHeight: 6,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('%${progress.toInt()} Tamamlandı', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(20)),
                child: const Text('Devam Et ➔', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDeckCard(Map<String, dynamic> deck) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.cardColorLight, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.menu_book_rounded, size: 32, color: Colors.black87),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(deck['title'] ?? 'Deste Adı', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('${deck['card_count'] ?? 0} Kart • ${deck['difficulty_level'] ?? "Başlangıç"}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: Text('Başla', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    final String rawDate = activity['activity_at'] ?? '';
    final String displayDate = rawDate.length > 10 ? rawDate.substring(0, 10) : rawDate;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(activity['message'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.black87)),
          ),
          const SizedBox(width: 12),
          Text(displayDate, style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}