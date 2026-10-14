import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/activity_service.dart';
// 1. ANA İLERLEME (PROGRESS) EKRANI (Dinamik Veri)

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final ActivityService _activityService = ActivityService();
  bool _isLoading = true;

  // İstatistik Verileri
  int _learnedDecksCount = 0;
  double _averageQuizSuccess = 0.0;
  int _totalStudyTimeSeconds = 0;

  // Grafik Verileri (Pzt'den Paz'a)
  final List<Map<String, dynamic>> _chartData = [
    {"day": "Pzt", "value": 0.0, "seconds": 0},
    {"day": "Sal", "value": 0.0, "seconds": 0},
    {"day": "Çar", "value": 0.0, "seconds": 0},
    {"day": "Per", "value": 0.0, "seconds": 0},
    {"day": "Cum", "value": 0.0, "seconds": 0},
    {"day": "Cmt", "value": 0.0, "seconds": 0},
    {"day": "Paz", "value": 0.0, "seconds": 0},
  ];

  // Son öğrenilen desteler listesi
  List<Map<String, dynamic>> _recentDecks = [];

  @override
  void initState() {
    super.initState();
    _loadProgressData();
  }

  Future<void> _loadProgressData() async {
    try {
      final progressList = await _activityService.getDeckProgress() ?? [];
      
      if (progressList.isEmpty && mounted) {
        setState(() => _isLoading = false);
        return;
      }

      int totalTime = 0;
      double totalScore = 0.0;
      int decksWithQuizzes = 0;

      final now = DateTime.now();
      List<int> weeklySeconds = List.filled(7, 0);
      int maxDaySeconds = 1; 

      List<Map<String, dynamic>> parsedRecentDecks = [];

      for (var item in progressList) {
        if (item is! Map) continue;

        // Backend'den gelen doğru key: "total_study_time"
        int timeSpent = int.tryParse(item['total_study_time']?.toString() ?? '0') ?? 0; 
        
        // Backend şu an success_rate göndermiyor, ileride eklenirse diye hazır tuttuk
        double successRate = double.tryParse(item['success_rate']?.toString() ?? '0') ?? 0.0;
        
        totalTime += timeSpent;
        if (successRate > 0) {
          totalScore += successRate;
          decksWithQuizzes++;
        }

        // Tarih null gelmiyorsa grafiğe (Öğrenme Aktivitesi) ekle
        if (item['last_studied_at'] != null && item['last_studied_at'] != "null") {
          DateTime lastStudied = DateTime.tryParse(item['last_studied_at'].toString()) ?? now;
          int differenceInDays = now.difference(lastStudied).inDays;
          
          if (differenceInDays < 7) {
            int weekdayIndex = lastStudied.weekday - 1; 
            weeklySeconds[weekdayIndex] += timeSpent;
            if (weeklySeconds[weekdayIndex] > maxDaySeconds) {
              maxDaySeconds = weeklySeconds[weekdayIndex];
            }
          }
        }

        // Son Öğrenilenler Listesi İçin Formatlama
        parsedRecentDecks.add({
          "deck_title": item['deck_title'] ?? item['deck']?['title'] ?? "İsimsiz Deste",
          "learned_cards": item['learned_cards'] ?? 0, // Backend göndermediği için şimdilik 0
          "last_studied_at": item['last_studied_at'],
          "full_data": item, 
        });
      }

      for (int i = 0; i < 7; i++) {
        _chartData[i]["seconds"] = weeklySeconds[i];
        _chartData[i]["value"] = weeklySeconds[i] / maxDaySeconds;
      }

      // Tarihe göre sırala (null olanları en sona at) ve ilk 3'ü al
      parsedRecentDecks.sort((a, b) {
        if (a['last_studied_at'] == null) return 1;
        if (b['last_studied_at'] == null) return -1;
        DateTime dateA = DateTime.tryParse(a['last_studied_at'].toString()) ?? DateTime.fromMillisecondsSinceEpoch(0);
        DateTime dateB = DateTime.tryParse(b['last_studied_at'].toString()) ?? DateTime.fromMillisecondsSinceEpoch(0);
        return dateB.compareTo(dateA);
      });

      if (mounted) {
        setState(() {
          _learnedDecksCount = progressList.length;
          _totalStudyTimeSeconds = totalTime;
          _averageQuizSuccess = decksWithQuizzes > 0 ? (totalScore / decksWithQuizzes) : 0.0;
          _recentDecks = parsedRecentDecks.take(3).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Progress veri yükleme hatası: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Tarih null gelirse uygulamayı çökertmemesi için güncellendi
  String _formatTimeAgo(String? dateStr) {
    if (dateStr == null || dateStr == "null" || dateStr.isEmpty) return "Henüz çalışılmadı";
    DateTime date = DateTime.tryParse(dateStr) ?? DateTime.now();
    Duration diff = DateTime.now().difference(date);
    if (diff.inDays > 7) return "${diff.inDays ~/ 7} hafta önce";
    if (diff.inDays > 0) return "${diff.inDays} gün önce";
    if (diff.inHours > 0) return "${diff.inHours} saat önce";
    if (diff.inMinutes > 0) return "${diff.inMinutes} dakika önce";
    return "Az önce";
  }

  String _formatDuration(int totalSeconds) {
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    return "$minutes dk $seconds sn";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "İlerleme",
          style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 24),
        ),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Öğrenme performansınızı ve ilerlemenizi takip edin.",
                    style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade400),
                  ),
                  const SizedBox(height: 24),

                  // ÜST ÖZET KARTLARI
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _buildSummaryCard("$_learnedDecksCount", "Öğrenilen\nDesteler")),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard("%${_averageQuizSuccess.toInt()}", "Quiz\nBaşarısı")),
                        const SizedBox(width: 12),
                        Expanded(child: _buildSummaryCard(_formatDuration(_totalStudyTimeSeconds), "Toplam\nÇalışma")),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  const Text(
                    "Öğrenme Aktivitesi",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 16),
                  _buildVerticalBarChart(),

                  const SizedBox(height: 32),

                  const Text(
                    "Son Öğrenilenler",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 16),
                  
                  _recentDecks.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text("Henüz bir çalışma aktivitesi bulunmuyor."),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _recentDecks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final deck = _recentDecks[index];
                            return _buildClickableDeckCard(
                              context: context,
                              title: deck["deck_title"],
                              subtitle: "${deck["learned_cards"]} kart öğrenildi",
                              timeText: _formatTimeAgo(deck["last_studied_at"]),
                              fullData: deck["full_data"],
                            );
                          },
                        ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade400, fontWeight: FontWeight.w600, height: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalBarChart() {
    // Grafikteki Y ekseni için en yüksek saniyeyi baz alarak 4 kademe oluşturma
    int maxSec = _chartData.map((e) => e['seconds'] as int).reduce((a, b) => a > b ? a : b);
    maxSec = maxSec == 0 ? 60 : maxSec; // 0'sa en az 1 dk gibi göster

    String fMins(double ratio) {
      int s = (maxSec * ratio).toInt();
      if (s < 60 && s > 0) return "$s sn";
      return "${s ~/ 60} dk";
    }

    return Container(
      height: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          // Y Ekseni (Gerçek değerlere göre dinamik oranlar)
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fMins(1.0), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.75), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.50), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.25), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const Text("0 dk", style: TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 14), 
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _chartData.map((data) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        width: 24,
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: data["value"] > 0 ? data["value"].clamp(0.05, 1.0) : 0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF6366F1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data["day"],
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade400),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClickableDeckCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String timeText,
    required Map<String, dynamic> fullData,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ActivityDetailScreen(deckTitle: title, progressData: fullData)),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.book_outlined, color: Colors.blueGrey.shade700, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade400)),
                ],
              ),
            ),
            Icon(Icons.timeline_rounded, color: Colors.cyan.shade400, size: 36),
            const SizedBox(width: 12),
            Text(timeText, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade300, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
// 2. AKTİVİTE DETAYI EKRANI (Dinamik Veri)
class ActivityDetailScreen extends StatelessWidget {
  final String deckTitle;
  final Map<String, dynamic> progressData;
  
  const ActivityDetailScreen({super.key, required this.deckTitle, required this.progressData});

  String _formatDuration(int totalSeconds) {
    int minutes = totalSeconds ~/ 60;
    int seconds = totalSeconds % 60;
    if (minutes == 0) return "$seconds sn";
    return "$minutes dk $seconds sn";
  }

  @override
  Widget build(BuildContext context) {
    // API'den gelen verileri güvenli şekilde ayıklama
    final int learnedCards = int.tryParse(progressData['learned_cards']?.toString() ?? '0') ?? 0;
    final double successRate = double.tryParse(progressData['success_rate']?.toString() ?? '0') ?? 0.0;
    final int studyTimeSeconds = int.tryParse(progressData['study_time']?.toString() ?? '0') ?? 0;
    
    // Quiz Geçmişi Dizisi (Eğer backend 'quiz_history' diye bir liste gönderiyorsa)
    final List<dynamic> quizHistory = progressData['quiz_history'] ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "$deckTitle - Aktivite Detayı",
              style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              "Bu destedeki çalışma ve quiz performansınız",
              style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade400, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // BAŞARI İLERLEMESİ GRAFİĞİ (Ortalama sonuca göre konumlanan çizgi)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Başarı İlerlemesi (Quiz Geçmişi)",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 20),
                  _buildLineChartMockup(successRate),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ORTADAKİ 3'LÜ KARTLAR (Dinamik veriler)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildDetailStatCard("ÇALIŞILAN\nKART", "$learnedCards", const Color(0xFF6366F1))),
                  const SizedBox(width: 12),
                  Expanded(child: _buildDetailStatCard("BAŞARI\nORANI", "%${successRate.toInt()}", Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildDetailStatCard("ÇALIŞMA\nSÜRESİ", _formatDuration(studyTimeSeconds), Colors.blue)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // GEÇMİŞ QUİZ DENEMELERİ (Dinamik Liste)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      "Geçmiş Quiz Denemeleri",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),
                  
                  // Tablo Başlıkları
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text("TARİH", style: _tableHeaderStyle())),
                        Expanded(flex: 2, child: Text("SORU", style: _tableHeaderStyle())),
                        Expanded(flex: 1, child: Text("D", style: _tableHeaderStyle(color: Colors.green))),
                        Expanded(flex: 1, child: Text("Y", style: _tableHeaderStyle(color: Colors.red))),
                        Expanded(flex: 2, child: Text("ORAN", textAlign: TextAlign.right, style: _tableHeaderStyle())),
                      ],
                    ),
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),

                  // Tablo Verisi (API'den liste geliyorsa döngüye alıyoruz)
                  if (quizHistory.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text("Bu deste için geçmiş quiz verisi bulunamadı."),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: quizHistory.length,
                      separatorBuilder: (_, __) => Divider(color: Colors.grey.shade100, height: 1),
                      itemBuilder: (context, index) {
                        final q = quizHistory[index];
                        final dateRaw = DateTime.tryParse(q['date']?.toString() ?? '') ?? DateTime.now();
                        final dateStr = DateFormat('dd MMM yyyy\nHH:mm', 'tr').format(dateRaw);
                        
                        final int total = int.tryParse(q['total_questions']?.toString() ?? '0') ?? 0;
                        final int correct = int.tryParse(q['correct_answers']?.toString() ?? '0') ?? 0;
                        final int wrong = int.tryParse(q['wrong_answers']?.toString() ?? '0') ?? 0;
                        final double rate = double.tryParse(q['success_rate']?.toString() ?? '0') ?? 0.0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                          child: Row(
                            children: [
                              Expanded(flex: 3, child: Text(dateStr, style: _tableDataStyle(size: 13))),
                              Expanded(flex: 2, child: Text("$total", style: _tableDataStyle())),
                              Expanded(flex: 1, child: Text("$correct", style: _tableDataStyle(color: Colors.green))),
                              Expanded(flex: 1, child: Text("$wrong", style: _tableDataStyle(color: Colors.red))),
                              Expanded(
                                flex: 2, 
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Container(
                                      width: 30, height: 6,
                                      alignment: Alignment.centerLeft,
                                      decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(3)),
                                      child: FractionallySizedBox(
                                        widthFactor: rate / 100,
                                        child: Container(
                                          decoration: BoxDecoration(color: const Color(0xFF6366F1), borderRadius: BorderRadius.circular(3)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text("%${rate.toInt()}", style: _tableDataStyle(size: 14)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChartMockup(double currentSuccessRate) {
    final List<String> yAxis = ["100%", "80%", "60%", "40%", "20%", "0%"];
    
    // Yüksekliği başarı oranına göre ayarlama (Bottom'dan yukarı doğru oran)
    double bottomPosition = (currentSuccessRate / 100) * 120; // Max yükseklik yaklaşık 120px

    return SizedBox(
      height: 160, 
      child: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: yAxis.map((val) {
              return Row(
                children: [
                  SizedBox(width: 36, child: Text(val, style: const TextStyle(fontSize: 11, color: Colors.grey))),
                  Expanded(child: Divider(color: Colors.grey.shade200, thickness: 1)),
                ],
              );
            }).toList(),
          ),
          Positioned(
            bottom: bottomPosition + 15, // Eksen hizasına oturtmak için +15 offset
            left: 40,
            child: Container(
              width: 12, height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF6366F1), width: 3),
              ),
            ),
          ),
          const Positioned(
            bottom: -5,
            left: 20,
            child: Text("Güncel Durum", style: TextStyle(fontSize: 11, color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailStatCard(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade400, height: 1.2)),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: valueColor)),
        ],
      ),
    );
  }

  TextStyle _tableHeaderStyle({Color? color}) {
    return TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color ?? Colors.blueGrey.shade400);
  }

  TextStyle _tableDataStyle({Color? color, double size = 15}) {
    return TextStyle(fontSize: size, fontWeight: FontWeight.bold, color: color ?? const Color(0xFF1E293B));
  }
}