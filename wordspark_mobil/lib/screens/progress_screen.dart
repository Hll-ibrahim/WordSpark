import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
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
      final data = await _activityService.getProgressSummary();
      
      if (data == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Dart'a null olmadığını garantiliyoruz
      final Map<String, dynamic> responseData = data;

      // 1. Haftalık Grafik Verilerini Yükle
      final List<dynamic> weeklySecs = responseData['weekly_seconds'] ?? List.filled(7, 0);
      int maxDaySeconds = 1;
      for (var sec in weeklySecs) {
        if ((sec as int) > maxDaySeconds) maxDaySeconds = sec as int;
      }

      for (int i = 0; i < 7; i++) {
        int sec = weeklySecs[i] as int;
        _chartData[i]["seconds"] = sec;
        _chartData[i]["value"] = sec / maxDaySeconds;
      }

      // 2. Son Öğrenilenler Listesini Düzenle
      final List<dynamic> recents = responseData['recent_decks'] ?? [];
      List<Map<String, dynamic>> parsedRecentDecks = recents.map((e) {
        return {
          "deck_title": e['deck_title'],
          "learned_cards": e['learned_cards'],
          "last_studied_at": e['last_studied_at'],
          "full_data": e,
        };
      }).toList();

      // 3. Ekrana Bas
      if (mounted) {
        setState(() {
          _learnedDecksCount = responseData['learned_decks_count'] ?? 0;
          _totalStudyTimeSeconds = responseData['total_study_time_seconds'] ?? 0;
          _averageQuizSuccess = (responseData['average_quiz_success'] ?? 0.0).toDouble();
          _recentDecks = parsedRecentDecks;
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
                              title: deck["deck_title"] ?? "İsimsiz",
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
    int maxSec = _chartData.map((e) => e['seconds'] as int).reduce((a, b) => a > b ? a : b);
    maxSec = maxSec == 0 ? 60 : maxSec;

    String fMins(double ratio) {
      int s = (maxSec * ratio).toInt();
      if (s == 0) return "0 sn";
      
      int m = s ~/ 60;
      int rSec = s % 60;
      
      if (m == 0) return "$s sn";
      if (rSec == 0) return "$m dk";
      return "$m dk $rSec sn"; // Hem dakikayı hem saniyeyi gösterir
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
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fMins(1.0), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.75), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.50), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(fMins(0.25), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const Text("0 sn", style: TextStyle(fontSize: 11, color: Colors.grey)),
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
                          heightFactor: data["value"] > 0 ? (data["value"] as double).clamp(0.05, 1.0) : 0,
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
// 2. AKTİVİTE DETAYI EKRANI (Mobil Odaklı UX)
class ActivityDetailScreen extends StatelessWidget {
  final String deckTitle;
  final Map<String, dynamic> progressData;
  
  const ActivityDetailScreen({super.key, required this.deckTitle, required this.progressData});

  @override
  Widget build(BuildContext context) {
    final List<dynamic> quizHistory = progressData['quiz_history'] ?? [];

    // Yeni UX Metriklerinin Hesaplanması
    int totalAttempts = quizHistory.length;
    double bestScore = 0.0;
    double lastScore = 0.0;

    if (quizHistory.isNotEmpty) {
      // Liste sondan başa doğru geldiği için ilk eleman 'son' denemedir
      lastScore = double.tryParse(quizHistory.first['success_rate']?.toString() ?? '0') ?? 0.0;
      
      for (var q in quizHistory) {
        double currentScore = double.tryParse(q['success_rate']?.toString() ?? '0') ?? 0.0;
        if (currentScore > bestScore) bestScore = currentScore;
      }
    }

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
              deckTitle,
              style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              "Performans ve Trend Analizi",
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
            // DİNAMİK EĞİLİM GRAFİĞİ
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
                    "Başarı Trendi",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 20),
                  _buildLineAreaChart(quizHistory),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // MOBİL ODAKLI ÖZET KARTLARI
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildDetailStatCard("TOPLAM\nDENEME", "$totalAttempts", const Color(0xFF6366F1))),
                  const SizedBox(width: 12),
                  Expanded(child: _buildDetailStatCard("EN İYİ\nSKOR", "%${bestScore.toInt()}", Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildDetailStatCard("SON\nSKOR", "%${lastScore.toInt()}", 
                    lastScore >= 80 ? Colors.green : (lastScore >= 50 ? Colors.orange : Colors.red))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // DETAYLI LİSTE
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
                      "Tüm Denemeler",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                  ),
                  Divider(color: Colors.grey.shade200, height: 1),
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
                        final dateRaw = DateTime.tryParse(q['date']?.toString() ?? '')?.toLocal() ?? DateTime.now();
                        final dateStr = DateFormat('dd.MM.yyyy\nHH:mm').format(dateRaw);
                        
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
                                        widthFactor: (rate / 100).clamp(0.0, 1.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: rate >= 80 ? Colors.green : (rate >= 50 ? Colors.orange : Colors.red),
                                            borderRadius: BorderRadius.circular(3),
                                          ),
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

  Widget _buildLineAreaChart(List<dynamic> history) {
    if (history.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text("Henüz grafik için veri yok", style: TextStyle(color: Colors.grey))),
      );
    }

    final chartData = history.reversed.toList();
    final List<double> points = [];

    for (var q in chartData) {
      points.add(double.tryParse(q['success_rate']?.toString() ?? '0') ?? 0.0);
    }

    return SizedBox(
      height: 180, // Gereksiz metin boşlukları alındı, grafik daha kompakt
      width: double.infinity,
      child: CustomPaint(
        painter: AreaLineChartPainter(points: points),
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

// X EKSENİ TEMİZLENMİŞ CUSTOM PAINTER
class AreaLineChartPainter extends CustomPainter {
  final List<double> points;

  AreaLineChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final double textWidth = 35.0;
    final double chartLeft = textWidth + 10;
    final double chartWidth = size.width - chartLeft;
    final double chartHeight = size.height; // Tam alan kullanımı

    final paintLine = Paint()
      ..color = const Color(0xFF6366F1)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final paintArea = Paint()
      ..color = const Color(0xFF6366F1).withOpacity(0.08)
      ..style = PaintingStyle.fill;

    final paintDotFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final paintDotBorder = Paint()
      ..color = const Color(0xFF6366F1)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final textStyle = TextStyle(color: Colors.grey.shade500, fontSize: 11);

    // Y Ekseni Yüzdeleri ve Grid Çizgileri
    final yLabels = ['100%', '80%', '60%', '40%', '20%', '0%'];
    for (int i = 0; i <= 5; i++) {
      double y = (chartHeight / 5) * i;
      // 0% tam alt çizgiye yapışmasın diye hafif yukarı itiyoruz
      double textY = y == chartHeight ? y - 12 : y - 6; 
      
      final textPainter = TextPainter(
        text: TextSpan(text: yLabels[i], style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: textWidth);
      textPainter.paint(canvas, Offset(0, textY));

      final gridPaint = Paint()
        ..color = Colors.grey.shade200
        ..strokeWidth = 1;
      canvas.drawLine(Offset(chartLeft, y), Offset(size.width, y), gridPaint);
    }

    // Nokta Koordinatları
    List<Offset> coords = [];
    double stepX = points.length > 1 ? chartWidth / (points.length - 1) : chartWidth / 2;
    
    for (int i = 0; i < points.length; i++) {
      double x = points.length == 1 ? chartLeft + stepX : chartLeft + (i * stepX);
      double y = chartHeight - ((points[i] / 100) * chartHeight);
      coords.add(Offset(x, y));
    }

    // Alt Alan Çizimi (Area)
    final pathArea = Path();
    pathArea.moveTo(coords.first.dx, chartHeight);
    for (var c in coords) {
      pathArea.lineTo(c.dx, c.dy);
    }
    pathArea.lineTo(coords.last.dx, chartHeight);
    pathArea.close();
    canvas.drawPath(pathArea, paintArea);

    // Trend Çizgisi
    final pathLine = Path();
    pathLine.moveTo(coords.first.dx, coords.first.dy);
    for (int i = 1; i < coords.length; i++) {
      pathLine.lineTo(coords[i].dx, coords[i].dy);
    }
    canvas.drawPath(pathLine, paintLine);

    // Veri Noktaları (Sadece nokta çiziliyor, yazı yok)
    for (int i = 0; i < coords.length; i++) {
      canvas.drawCircle(coords[i], 5, paintDotFill);
      canvas.drawCircle(coords[i], 5, paintDotBorder);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}