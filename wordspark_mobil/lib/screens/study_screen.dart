import 'package:flutter/material.dart';
import 'dart:math';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import '../services/activity_service.dart';
import 'learn_screen.dart';
import 'deck_finished_screen.dart';

class StudyScreen extends StatefulWidget {
  final Deck deck;
  final List<Map<String, dynamic>>? initialCards;

  const StudyScreen({super.key, required this.deck, this.initialCards});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  final ActivityService _activityService = ActivityService();
  List<Map<String, dynamic>> _cards = [];
  bool _isLoading = true;
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _knownCards = [];
  final List<Map<String, dynamic>> _unknownCards = [];

  final FlutterTts flutterTts = FlutterTts();

  double _panX = 0;
  double _panY = 0;
  double _angle = 0;
  int _animDuration = 0;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _initTts();

    if (widget.initialCards != null && widget.initialCards!.isNotEmpty) {
      _cards = List.from(widget.initialCards!);
      _isLoading = false;
    } else {
      _fetchCardsFromApi();
    }
  }

  Future<void> _fetchCardsFromApi() async {
    try {
      final results = await Future.wait([
        CardService().getCards(deckId: int.parse(widget.deck.id)),
        _activityService.getFavoriteCards(),
      ]);

      final fetchedCards = results[0] ?? [];
      final favCards = results[1] ?? [];

      final Set<int> favCardIds = {};
      for (var item in favCards) {
        final id = ActivityService.extractCardId(item);
        if (id != null) favCardIds.add(id);
      }

      if (mounted) {
        setState(() {
          if (fetchedCards.isNotEmpty) {
            _cards = fetchedCards.map((card) {
              final int cId = int.parse(card["id"].toString());
              return {
                "id": cId,
                "front": card["front"] ?? "",
                "back": card["back"] ?? "",
                "exFront": card["example_sentence"] ?? "",
                "exBack": "",
                "isFavorite": (card["is_favorited"] == true) || favCardIds.contains(cId),
              };
            }).toList();
          } else {
            _cards = [];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cards = [];
          _isLoading = false;
        });
      }
      print("Çalışma ekranı kart çekme hatası: $e");
    }
  }

  Future<void> _initTts() async {
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }

  Future<void> _speak(String text, String languageCode) async {
    if (text.trim().isEmpty) return;
    await flutterTts.setLanguage(languageCode);
    await flutterTts.speak(text);
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  void _nextCard(bool known) {
    if (known) {
      _knownCards.add(_cards[_currentIndex]);
    } else {
      _unknownCards.add(_cards[_currentIndex]);
    }

    if (_currentIndex < _cards.length - 1) {
      setState(() {
        _currentIndex++;
        _panX = 0;
        _panY = 0;
        _angle = 0;
        _animDuration = 0;
        _isFlipped = false;
      });
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => DeckFinishedScreen(
            deck: widget.deck,
            knownCards: _knownCards,
            unknownCards: _unknownCards,
          ),
        ),
      );
    }
  }

  void _onPanStart(DragStartDetails details) {
    setState(() => _animDuration = 0);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _panX += details.delta.dx;
      _panY += details.delta.dy;
      _angle = (_panX / MediaQuery.of(context).size.width) * (pi / 8);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final threshold = MediaQuery.of(context).size.width * 0.3;

    if (_panX > threshold) {
      setState(() {
        _animDuration = 300;
        _panX = MediaQuery.of(context).size.width + 100;
        _angle = pi / 4;
      });
      Future.delayed(const Duration(milliseconds: 300), () => _nextCard(true));
    } else if (_panX < -threshold) {
      setState(() {
        _animDuration = 300;
        _panX = -MediaQuery.of(context).size.width - 100;
        _angle = -pi / 4;
      });
      Future.delayed(const Duration(milliseconds: 300), () => _nextCard(false));
    } else {
      setState(() {
        _animDuration = 300;
        _panX = 0;
        _panY = 0;
        _angle = 0;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final card = _cards[_currentIndex];
    final int cardId = int.parse(card["id"].toString());
    final bool oldStatus = card["isFavorite"] ?? false;

    setState(() {
      _cards[_currentIndex]["isFavorite"] = !oldStatus;
    });

    final bool newStatus = await _activityService.toggleCardFavorite(cardId, oldStatus);

    if (mounted && newStatus != !oldStatus) {
      setState(() {
        _cards[_currentIndex]["isFavorite"] = newStatus;
      });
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
            onPressed: () {
              flutterTts.stop(); // Ses motorunu güvenle durdur
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
              // Eğer stack kırıldıysa MainLayout'a güvenli dönüş yap
                Navigator.pushReplacementNamed(context, '/'); 
              }
          },
        ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_cards.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text("Öğren", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              "Bu destede çalışılacak kelime bulunmuyor. Lütfen önce kart ekleyin.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.blueGrey),
            ),
          ),
        ),
      );
    }

    final isFinished = _currentIndex >= _cards.length;
    final progress = isFinished ? 1.0 : (_currentIndex / _cards.length);
    final currentCard = isFinished ? null : _cards[_currentIndex];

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
          "Kart ${_currentIndex + 1} / ${_cards.length}",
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
      body: isFinished
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 12.0),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          if (_currentIndex < _cards.length - 1)
                            Transform.scale(
                              scale: 0.95,
                              child: _buildCardUI(
                                word: _cards[_currentIndex + 1]["front"],
                                example: _cards[_currentIndex + 1]["exFront"],
                                isFront: true,
                                overlayColor: Colors.transparent,
                              ),
                            ),
                          AnimatedPositioned(
                            duration: Duration(milliseconds: _animDuration),
                            curve: Curves.easeOut,
                            left: _panX,
                            top: _panY,
                            child: GestureDetector(
                              onPanStart: _onPanStart,
                              onPanUpdate: _onPanUpdate,
                              onPanEnd: _onPanEnd,
                              onTap: () {
                                setState(() {
                                  _isFlipped = !_isFlipped;
                                });
                              },
                              child: AnimatedContainer(
                                duration: Duration(milliseconds: _animDuration),
                                transformAlignment: Alignment.center,
                                transform: Matrix4.identity()..rotateZ(_angle),
                                child: TweenAnimationBuilder(
                                  tween: Tween<double>(begin: 0, end: _isFlipped ? pi : 0),
                                  duration: const Duration(milliseconds: 300),
                                  builder: (context, double value, child) {
                                    bool isFrontVisible = value < (pi / 2);

                                    Color overlayColor = Colors.transparent;
                                    if (_panX > 0) {
                                      overlayColor = Colors.green.withOpacity((_panX / 200).clamp(0.0, 0.4));
                                    } else if (_panX < 0) {
                                      overlayColor = Colors.red.withOpacity((_panX.abs() / 200).clamp(0.0, 0.4));
                                    }

                                    return Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()
                                        ..setEntry(3, 2, 0.001)
                                        ..rotateY(value),
                                      child: _buildCardUI(
                                        word: isFrontVisible
                                            ? _cards[_currentIndex]["front"]
                                            : _cards[_currentIndex]["back"],
                                        example: isFrontVisible
                                            ? _cards[_currentIndex]["exFront"]
                                            : _cards[_currentIndex]["exBack"],
                                        isFront: isFrontVisible,
                                        overlayColor: overlayColor,
                                        isFlippedTransform: !isFrontVisible,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 32.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildBottomButton(
                            icon: currentCard?["isFavorite"] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            iconColor: currentCard?["isFavorite"] == true ? Colors.redAccent : Colors.black87,
                            text: currentCard?["isFavorite"] == true ? "Favorilerde" : "Favorilere Ekle",
                            onTap: _toggleFavorite,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildBottomButton(
                            icon: Icons.volume_up_outlined,
                            text: "Telaffuz Dinle",
                            onTap: () {
                              if (currentCard != null) {
                                if (!_isFlipped) {
                                  _speak(currentCard["front"], "en-US");
                                } else {
                                  _speak(currentCard["back"], "tr-TR");
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCardUI({
    required String word,
    required String example,
    required bool isFront,
    required Color overlayColor,
    bool isFlippedTransform = false,
  }) {
    return Container(
      width: MediaQuery.of(context).size.width - 48,
      height: MediaQuery.of(context).size.height * 0.60,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Transform(
            alignment: Alignment.center,
            transform: isFlippedTransform ? (Matrix4.identity()..rotateY(pi)) : Matrix4.identity(),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: Icon(Icons.flip, color: Colors.grey.shade300, size: 24),
                  ),
                  const Spacer(flex: 4),
                  Text(
                    word,
                    style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(flex: 3),
                  if (example.isNotEmpty)
                    Text(
                      "\"$example\"",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.blueGrey.shade500, height: 1.4),
                    ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
          if (overlayColor != Colors.transparent)
            Container(decoration: BoxDecoration(color: overlayColor, borderRadius: BorderRadius.circular(24))),
          if (overlayColor != Colors.transparent)
            Positioned(
              top: 40,
              left: _panX < 0 ? null : 40,
              right: _panX > 0 ? null : 40,
              child: Transform.rotate(
                angle: _panX > 0 ? -pi / 8 : pi / 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: _panX > 0 ? Colors.green.shade700 : Colors.red.shade700, width: 4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _panX > 0 ? "BİLİYORUM" : "BİLMİYORUM",
                    style: TextStyle(
                      color: _panX > 0 ? Colors.green.shade700 : Colors.red.shade700,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomButton({
    required IconData icon,
    Color? iconColor,
    required String text,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: iconColor ?? Colors.black87),
              const SizedBox(width: 6),
              Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
            ],
          ),
        ),
      ),
    );
  }
}