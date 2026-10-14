import 'package:flutter/material.dart';
import 'dart:math';
import '../core/theme.dart';
import '../services/card_service.dart';
import 'learn_screen.dart';
import 'quiz_result_screen.dart';
import '../services/activity_service.dart';

class QuizScreen extends StatefulWidget {
  final Deck deck;
  final List<Map<String, dynamic>>? initialCards; 

  const QuizScreen({super.key, required this.deck, this.initialCards});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _allDeckCards = []; 
  bool _isLoading = true;

  final Stopwatch _stopwatch = Stopwatch();
  int _currentIndex = 0;
  int? _selectedOptionIndex;
  bool _isAnswered = false;
  bool _isWrongAnswer = false;

  int _correctCount = 0;
  int _wrongCount = 0;
  final List<Map<String, dynamic>> _wrongCards = [];

  @override
  void initState() {
    super.initState();
    _fetchCardsAndBuildQuiz();
  }

  Future<void> _fetchCardsAndBuildQuiz() async {
    try {
      // 1. EĞER DIŞARIDAN KART GÖNDERİLDİYSE (Favoriler veya Yanlışları Tekrar Çöz) API'YE GİTME
      if (widget.initialCards != null && widget.initialCards!.isNotEmpty) {
        _allDeckCards = List<Map<String, dynamic>>.from(widget.initialCards!);
        _buildQuestions(_allDeckCards);
        return;
      }

      // 2. NORMAL DESTE İSE (API'den Çekilecekse)
      final int? parsedId = int.tryParse(widget.deck.id);
      if (parsedId == null) {
        if (mounted) {
          setState(() {
            _questions = [];
            _isLoading = false;
          });
        }
        return;
      }

      final fetchedCards = await CardService().getCards(deckId: parsedId);
      if (!mounted) return;

      if (fetchedCards != null && fetchedCards.isNotEmpty) {
        _allDeckCards = fetchedCards.map((card) {
          return {
            "id": card["id"],
            "front": (card["front"] ?? "").toString(),
            "back": (card["back"] ?? "").toString(),
            "exFront": (card["example_sentence"] ?? "").toString(),
            "isFavorite": card["is_favorited"] ?? false,
          };
        }).toList();

        _buildQuestions(_allDeckCards);
      } else {
        setState(() {
          _questions = [];
          _isLoading = false;
          _stopwatch.start();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _questions = [];
          _isLoading = false;
        });
      }
      print("Quiz ekranı kart çekme hatası: $e");
    }
  }

  void _buildQuestions(List<Map<String, dynamic>> sourceCards) {
    final random = Random();
    sourceCards.shuffle(random);

    final int questionLimit = sourceCards.length;
    final List<Map<String, dynamic>> generated = [];

    // Destede 4'ten az kelime varsa şıkları tamamlamak için yedek kelimeler
    final List<String> fallbackTR = ["Elma", "Okul", "Kitap", "Kalem", "Masa", "Bilgisayar", "Su", "Zaman"];
    final List<String> fallbackEN = ["apple", "school", "book", "pencil", "table", "water", "time", "house"];

    for (int i = 0; i < questionLimit; i++) {
      final card = sourceCards[i];
      final String front = card["front"];
      final String back = card["back"];
      final String exFront = card["exFront"] ?? "";

      // Eğer örnek cümle varsa ve kelime cümlenin içinde geçiyorsa %40 ihtimalle Boşluk Doldurma sorusu yap
      bool makeFillInBlank = false;
      String blankSentence = "";
      if (exFront.isNotEmpty && front.isNotEmpty) {
        final regExp = RegExp(RegExp.escape(front), caseSensitive: false);
        if (regExp.hasMatch(exFront) && random.nextDouble() < 0.4) {
          makeFillInBlank = true;
          blankSentence = exFront.replaceAll(regExp, "__________");
        }
      }

      if (makeFillInBlank) {
        // İNGİLİZCE BOŞLUK DOLDURMA SORUSU
        List<String> wrongOptions = _allDeckCards
            .map((c) => c["front"].toString())
            .where((w) => w.isNotEmpty && w.toLowerCase() != front.toLowerCase())
            .toSet()
            .toList();

        for (var fb in fallbackEN) {
          if (wrongOptions.length >= 3) break;
          if (fb.toLowerCase() != front.toLowerCase() && !wrongOptions.contains(fb)) {
            wrongOptions.add(fb);
          }
        }

        wrongOptions.shuffle(random);
        final List<String> rawOptions = [front, ...wrongOptions.take(3)]..shuffle(random);
        final int correctIndex = rawOptions.indexOf(front);
        final List<String> prefixes = ["A. ", "B. ", "C. ", "D. "];

        generated.add({
          "question": blankSentence,
          "options": List.generate(4, (idx) => "${prefixes[idx]}${rawOptions[idx]}"),
          "correctIndex": correctIndex,
          "card": card,
        });
      } else {
        // KLASİK KELİME ANLAMI SORUSU
        List<String> wrongOptions = _allDeckCards
            .map((c) => c["back"].toString())
            .where((w) => w.isNotEmpty && w.toLowerCase() != back.toLowerCase())
            .toSet()
            .toList();

        for (var fb in fallbackTR) {
          if (wrongOptions.length >= 3) break;
          if (fb.toLowerCase() != back.toLowerCase() && !wrongOptions.contains(fb)) {
            wrongOptions.add(fb);
          }
        }

        wrongOptions.shuffle(random);
        final List<String> rawOptions = [back, ...wrongOptions.take(3)]..shuffle(random);
        final int correctIndex = rawOptions.indexOf(back);
        final List<String> prefixes = ["A. ", "B. ", "C. ", "D. "];

        generated.add({
          "question": "\"$front\" kelimesinin Türkçe karşılığı hangisidir?",
          "options": List.generate(4, (idx) => "${prefixes[idx]}${rawOptions[idx]}"),
          "correctIndex": correctIndex,
          "card": card,
        });
      }
    }

    setState(() {
      _questions = generated;
      _isLoading = false;
    });
  }

  void _selectOption(int index) {
    if (_isAnswered) return;

    final currentQ = _questions[_currentIndex];
    final bool isCorrect = index == currentQ["correctIndex"];

    setState(() {
      _selectedOptionIndex = index;
      _isAnswered = true;
      _isWrongAnswer = !isCorrect;
    });

    if (isCorrect) {
      _correctCount++;
      // DOĞRUYSA: 600ms sonra otomatik olarak sıradaki soruya geç
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          _goToNextOrFinish();
        }
      });
    } else {
      // YANLIŞSA: Ekranda kal, yanlış listesine ekle ve kullanıcının "Sonraki soru" butonuna basmasını bekle
      _wrongCount++;
      _wrongCards.add(currentQ["card"]);
    }
  }

  // "Sonraki soru" butonuna basıldığında çalışan fonksiyon
  void _onNextButtonPressed() {
    // Eğer doğru cevap verildiyse zaten otomatik geçiyor, çift tıklamayı engelle
    if (_isAnswered && !_isWrongAnswer) return;

    // Eğer hiçbir şık seçilmeden "Sonraki soru"ya basıldıysa (Boş bırakıldı / Atlandı)
    if (!_isAnswered) {
      _wrongCount++;
      _wrongCards.add(_questions[_currentIndex]["card"]);
    }

    _goToNextOrFinish();
  }

  void _goToNextOrFinish() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionIndex = null;
        _isAnswered = false;
        _isWrongAnswer = false;
      });
    } else {
      // 1. Süreyi durdur ve saniyeyi al
      _stopwatch.stop();
      final int studyTimeSeconds = _stopwatch.elapsed.inSeconds;

      // 2. Başarı oranını hesapla
      final int totalQuestions = _correctCount + _wrongCount;
      final double successRate = totalQuestions > 0 ? (_correctCount / totalQuestions) * 100 : 0.0;
      
      // 3. Deste ID'sini al
      final int deckId = int.tryParse(widget.deck.id) ?? 0;

      // 4. Veriyi arka plana (Django'ya) gönder
      if (deckId > 0) {
        ActivityService().createDeckProgress({
          "deck": deckId,
          "total_study_time": studyTimeSeconds,
          "success_rate": successRate,
          "learned_cards": _correctCount, // Doğru bilinenleri öğrenilmiş kart say
        }).then((_) {
          print("Quiz sonucu başarıyla kaydedildi: $studyTimeSeconds saniye, %$successRate başarı.");
        });
      }

      // 5. Sonuç ekranına git
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultScreen(
            deck: widget.deck,
            correctCount: _correctCount,
            wrongCount: _wrongCount,
            wrongCards: _wrongCards,
          ),
        ),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text("Quiz", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              "Bu destede quiz oluşturmak için henüz kelime bulunmuyor. Lütfen önce kart ekleyin.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.blueGrey),
            ),
          ),
        ),
      );
    }

    final currentQ = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Kart ${_currentIndex + 1} / ${_questions.length}",
          style: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                minHeight: 6,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // ÜST KISIM: Soru Kartı
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          "1 Puan",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            currentQ["question"],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ORTA KISIM: 2x2 Şıklar Grid'i
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 2.1,
                ),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return _buildOptionButton(index, currentQ["options"][index], currentQ["correctIndex"]);
                },
              ),

              const SizedBox(height: 28),

              // ALT KISIM: Her zaman görünen "Sonraki soru" Butonu
              SizedBox(
                height: 56,
                child: Center(
                  child: ElevatedButton(
                    onPressed: (_isAnswered && !_isWrongAnswer) ? null : _onNextButtonPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isWrongAnswer ? AppTheme.primaryColor : Colors.white,
                      foregroundColor: _isWrongAnswer ? Colors.white : Colors.black87,
                      disabledBackgroundColor: Colors.white,
                      elevation: _isWrongAnswer ? 4 : 2,
                      shadowColor: _isWrongAnswer
                          ? AppTheme.primaryColor.withOpacity(0.3)
                          : Colors.black.withOpacity(0.06),
                      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: _isWrongAnswer
                            ? BorderSide.none
                            : BorderSide(color: Colors.grey.shade300, width: 1.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentIndex == _questions.length - 1 ? "Sonuçları Gör" : "Sonraki soru",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _isWrongAnswer ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: _isWrongAnswer ? Colors.white : Colors.black87,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton(int index, String text, int correctIndex) {
    Color bgColor = Colors.white;
    Color borderColor = Colors.grey.shade300;
    Color textColor = const Color(0xFF1E293B);

    if (_isAnswered) {
      if (index == correctIndex) {
        bgColor = Colors.green.shade50;
        borderColor = Colors.green.shade500;
        textColor = Colors.green.shade800;
      } else if (index == _selectedOptionIndex) {
        bgColor = Colors.red.shade50;
        borderColor = Colors.red.shade500;
        textColor = Colors.red.shade800;
      }
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _selectOption(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: _isAnswered && (index == correctIndex || index == _selectedOptionIndex) ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}