import 'package:flutter/material.dart';
import '../core/theme.dart'; 
import 'deck_detail_screen.dart';

// 1. Veri Modeli
class Deck {
  final String id;
  final String title;
  final int cardCount;
  final String difficulty;
  final String category;
  final bool isFavorite;
  final bool isMine;
  final DateTime createdAt;
  final int popularityScore;

  Deck({
    required this.id,
    required this.title,
    required this.cardCount,
    required this.difficulty,
    required this.category,
    required this.isFavorite,
    required this.isMine,
    required this.createdAt,
    required this.popularityScore,
  });
}

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  // 2. Geçici Veriler (Dummy Data)
  final List<Deck> dummyDecks = [
    Deck(id: '1', title: 'Temel İngilizce', cardCount: 250, difficulty: 'Başlangıç', category: 'Günlük Dil', isFavorite: true, isMine: true, createdAt: DateTime.now().subtract(const Duration(days: 10)), popularityScore: 1500),
    Deck(id: '2', title: 'Türkçe Kelimeler', cardCount: 250, difficulty: 'Başlangıç', category: 'Günlük Dil', isFavorite: true, isMine: true, createdAt: DateTime.now().subtract(const Duration(days: 5)), popularityScore: 800),
    Deck(id: '3', title: 'TOEFL Kelimeleri', cardCount: 350, difficulty: 'İleri', category: 'TOEFL', isFavorite: false, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 20)), popularityScore: 5000),
    Deck(id: '4', title: 'İş İngilizcesi', cardCount: 200, difficulty: 'Orta', category: 'YDS', isFavorite: false, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 2)), popularityScore: 300),
    Deck(id: '5', title: 'YDS Phrasal Verbs', cardCount: 150, difficulty: 'Orta', category: 'YDS', isFavorite: true, isMine: true, createdAt: DateTime.now().subtract(const Duration(days: 1)), popularityScore: 1200),
    Deck(id: '6', title: 'TOEFL Advanced Vocab', cardCount: 600, difficulty: 'İleri', category: 'TOEFL', isFavorite: false, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 30)), popularityScore: 8500),
    Deck(id: '7', title: 'B1-B2 Günlük İfadeler', cardCount: 200, difficulty: 'Orta', category: 'Günlük Dil', isFavorite: true, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 10)), popularityScore: 2400),
    Deck(id: '8', title: 'İleri Seviye Günlük Dil', cardCount: 300, difficulty: 'İleri', category: 'Günlük Dil', isFavorite: false, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 20)), popularityScore: 1100),
    Deck(id: '9', title: 'TOEFL Başlangıç Listesi', cardCount: 100, difficulty: 'Başlangıç', category: 'TOEFL', isFavorite: false, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 3)), popularityScore: 900),
    Deck(id: '10', title: 'YDS Gramer Odaklı', cardCount: 250, difficulty: 'Orta', category: 'YDS', isFavorite: true, isMine: false, createdAt: DateTime.now().subtract(const Duration(days: 8)), popularityScore: 4100),
  ];

  String searchQuery = '';
  String? selectedOwnership; 
  String? selectedDifficulty; 
  String? selectedCategory; 
  String selectedSort = 'En Yeniler';

  // Filtreleme ve Sıralama Fonksiyonu
  List<Deck> get filteredAndSortedDecks {
    List<Deck> filtered = dummyDecks.where((deck) {
      bool matchSearch = deck.title.toLowerCase().contains(searchQuery.toLowerCase());
      
      bool matchOwnership = true;
      if (selectedOwnership == 'Benim Destelerim') {
        matchOwnership = deck.isMine;
      } else if (selectedOwnership == 'Topluluk Desteleri') {
        matchOwnership = !deck.isMine;
      }

      bool matchDifficulty = selectedDifficulty == null || deck.difficulty == selectedDifficulty;
      bool matchCategory = selectedCategory == null || deck.category == selectedCategory;

      return matchSearch && matchOwnership && matchDifficulty && matchCategory;
    }).toList();

    if (selectedSort == 'En Yeniler') {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (selectedSort == 'En Popüler') {
      filtered.sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    } else if (selectedSort == 'Alfabetik (A-Z)') {
      filtered.sort((a, b) => a.title.compareTo(b.title));
    }

    return filtered;
  }

  Widget _buildModernDropdown({
    required String title,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.blueGrey.shade700)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              icon: Icon(Icons.keyboard_arrow_down, color: Colors.blueGrey.shade400),
              items: items.map((String val) {
                return DropdownMenuItem<String>(
                  value: val,
                  child: Text(val, style: const TextStyle(fontSize: 15)),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // Filtre Menüsünü Açma
  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFF8F9FA),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Filtrele ve Sırala", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    _buildModernDropdown(
                      title: "Sıralama",
                      value: selectedSort,
                      items: ['En Yeniler', 'En Popüler', 'Alfabetik (A-Z)'],
                      onChanged: (val) => setModalState(() => selectedSort = val!),
                    ),
                    
                    _buildModernDropdown(
                      title: "Desteler",
                      value: selectedOwnership ?? 'Tümü', 
                      items: ['Tümü', 'Benim Destelerim', 'Topluluk Desteleri'],
                      onChanged: (val) => setModalState(() => selectedOwnership = val == 'Tümü' ? null : val),
                    ),

                    _buildModernDropdown(
                      title: "Zorluk Seviyesi",
                      value: selectedDifficulty ?? 'Tümü',
                      items: ['Tümü', 'Başlangıç', 'Orta', 'İleri'],
                      onChanged: (val) => setModalState(() => selectedDifficulty = val == 'Tümü' ? null : val),
                    ),

                    _buildModernDropdown(
                      title: "Kategori",
                      value: selectedCategory ?? 'Tümü',
                      items: ['Tümü', 'TOEFL', 'YDS', 'Günlük Dil'],
                      onChanged: (val) => setModalState(() => selectedCategory = val == 'Tümü' ? null : val),
                    ),

                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              side: BorderSide(color: Colors.grey.shade400),
                            ),
                            onPressed: () {
                              setModalState(() {
                                selectedOwnership = null;
                                selectedDifficulty = null;
                                selectedCategory = null;
                                selectedSort = 'En Yeniler';
                              });
                              setState(() {}); // Ekranda filtreleri anında sıfırla
                            },
                            child: Text("Temizle", style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor, 
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            onPressed: () {
                              setState(() {}); // Listeyi güncelle
                              Navigator.pop(context); // Menüyü kapat
                            },
                            child: const Text("Uygula", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Deck> displayDecks = filteredAndSortedDecks;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    "WordSpark",
                    style: TextStyle(
                      color: Color(0xFF1E293B),
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: "Deste Ara...",
                          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                          prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 22),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text(
                "Öğren",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900),
              ),
              const SizedBox(height: 6),
              Text(
                "Çalışmak istediğiniz desteyi seçin.",
                style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 15),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Tüm Desteler",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.blueGrey.shade800),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _showFilterModal, // Doğru kullanım
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            Text("Filtrele", style: TextStyle(color: Colors.blueGrey.shade600, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 4),
                            Icon(Icons.tune, color: Colors.blueGrey.shade600, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              displayDecks.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          children: [
                            Icon(Icons.search_off, size: 48, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text("Sonuç bulunamadı.", style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayDecks.length,
                      itemBuilder: (context, index) {
                        final deck = displayDecks[index];
                        return _buildDeckCard(deck);
                      },
                    ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeckCard(Deck deck) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DeckDetailScreen(deck: deck),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    deck.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                  ),
                ),
                GestureDetector(
                  onTap: () {},
                  child: Icon(
                    deck.isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: deck.isFavorite ? Colors.redAccent : Colors.grey.shade400,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildInfoChip(Icons.style, "${deck.cardCount} Kart", Colors.blue.shade50, Colors.blue.shade700),
                const SizedBox(width: 8),
                _buildInfoChip(Icons.bar_chart, deck.difficulty, Colors.orange.shade50, Colors.orange.shade700),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  deck.category,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade300),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor, 
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ]
                  ),
                  child: const Row(
                    children: [
                      Text("İncele", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                    ],
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}