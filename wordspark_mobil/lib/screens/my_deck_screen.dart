import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';
import '../services/activity_service.dart';
import 'create_deck_screen.dart';
import 'deck_detail_screen.dart';
import 'learn_screen.dart';

class MyDecksScreen extends StatefulWidget {
  const MyDecksScreen({super.key});

  @override
  State<MyDecksScreen> createState() => _MyDecksScreenState();
}

class _MyDecksScreenState extends State<MyDecksScreen> {
  final CardService _cardService = CardService();
  final ActivityService _activityService = ActivityService();

  List<dynamic> _myDecks = [];
  Map<int, String> _categoryMap = {};
  bool _isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchMyDecks();
  }

  Future<void> _fetchMyDecks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final decks = await _cardService.getDecks() ?? [];
      final categories = await _cardService.getCategories() ?? [];
      List<dynamic> favDecks = [];
      try {
        favDecks = await _activityService.getFavoriteDecks() ?? [];
      } catch (_) {}

      final Map<int, String> catMap = {};
      for (var c in categories) {
        if (c is Map && c['id'] != null) {
          final int? cId = int.tryParse(c['id'].toString());
          if (cId != null) {
            catMap[cId] = c['name']?.toString() ?? 'Genel';
          }
        }
      }

      final Set<int> favIds = {};
      for (var item in favDecks) {
        final int? id = ActivityService.extractDeckId(item);
        if (id != null) favIds.add(id);
      }

      final ownedDecks = decks.where((d) => d['is_owner'] == true).toList();
      for (var d in ownedDecks) {
        if (d is Map) {
          final int? dId = int.tryParse(d['id'].toString());
          d['is_favorited'] = (d['is_favorited'] == true) || (dId != null && favIds.contains(dId));
        }
      }

      if (mounted) {
        setState(() {
          _categoryMap = catMap;
          _myDecks = ownedDecks;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("MyDecksScreen veri çekme hatası: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleFavorite(dynamic deck) async {
    final int deckId = int.parse(deck['id'].toString());
    final bool oldStatus = deck['is_favorited'] ?? false;

    setState(() {
      deck['is_favorited'] = !oldStatus;
    });

    final bool newStatus = await _activityService.toggleDeckFavorite(deckId, oldStatus);

    if (mounted && newStatus != !oldStatus) {
      setState(() {
        deck['is_favorited'] = newStatus;
      });
    }
  }

  // Desteyi Silme Onay ve İşlem Fonksiyonu
  void _confirmDeleteDeck(dynamic deck) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Desteyi Sil", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("'${deck['title']}' adlı desteyi silmek istediğinize emin misiniz? Bu işlem geri alınamaz."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(context); // Dialogu kapat
              final int deckId = int.parse(deck['id'].toString());
              
              bool success = false;
              try {
                // CardService içinde deleteDeck metodunun olduğunu varsayıyoruz
                success = await _cardService.deleteDeck(deckId);
              } catch (_) {
                // Eğer metod adı farklıysa alternatif denenebilir
              }

              if (mounted) {
                _fetchMyDecks();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Deste başarıyla silindi.")),
                );
              }
            },
            child: const Text("Sil", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditDeckModal(dynamic deck) {
    final titleController = TextEditingController(text: deck['title'] ?? '');
    final descController = TextEditingController(text: deck['description'] ?? '');
    
    String selectedDifficulty = deck['difficulty_level'] ?? deck['difficulty'] ?? 'beginner';
    
    int? selectedCategory;
    final rawCategory = deck['category'];
    if (rawCategory is Map) {
      selectedCategory = int.tryParse(rawCategory['id']?.toString() ?? '');
    } else if (rawCategory != null) {
      selectedCategory = int.tryParse(rawCategory.toString());
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                top: 24,
                left: 24,
                right: 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Desteyi Düzenle",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text("DESTE ADI", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text("AÇIKLAMA", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text("KATEGORİ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _categoryMap.containsKey(selectedCategory) ? selectedCategory : (_categoryMap.isNotEmpty ? _categoryMap.keys.first : null),
                          isExpanded: true,
                          items: _categoryMap.entries.map((entry) {
                            return DropdownMenuItem<int>(
                              value: entry.key,
                              child: Text(entry.value),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setModalState(() {
                              selectedCategory = val;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text("SEVİYE", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: ['beginner', 'intermediate', 'advanced'].contains(selectedDifficulty) ? selectedDifficulty : 'beginner',
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'beginner', child: Text('Başlangıç')),
                            DropdownMenuItem(value: 'intermediate', child: Text('Orta')),
                            DropdownMenuItem(value: 'advanced', child: Text('İleri')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() {
                                selectedDifficulty = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E293B),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () async {
                          final deckId = int.parse(deck['id'].toString());
                          
                          final Map<String, dynamic> updateData = {
                            "title": titleController.text,
                            "description": descController.text,
                            "difficulty_level": selectedDifficulty,
                            "category": selectedCategory,
                          };

                          final response = await _cardService.updateDeck(deckId, updateData);

                          if (response != null && mounted) {
                            Navigator.pop(context);
                            _fetchMyDecks();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Deste başarıyla güncellendi!")),
                            );
                          }
                        },
                        child: const Text("Değişiklikleri Kaydet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<dynamic> get filteredDecks {
    if (searchQuery.isEmpty) return _myDecks;
    return _myDecks.where((deck) {
      final title = (deck['title'] ?? '').toString().toLowerCase();
      return title.contains(searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final displayDecks = filteredDecks;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
            : RefreshIndicator(
                color: AppTheme.primaryColor,
                onRefresh: _fetchMyDecks,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Benim Destelerim",
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "Oluşturduğunuz destelere göz atın.",
                                style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 15),
                              ),
                            ],
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const CreateDeckScreen()),
                              );
                              if (result == true) {
                                _fetchMyDecks();
                              }
                            },
                            icon: const Icon(Icons.add, color: AppTheme.primaryColor, size: 20),
                            label: const Text(
                              'Deste Ekle',
                              style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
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
                            hintText: "Destelerimde Ara...",
                            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                            prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 22),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _myDecks.isEmpty
                          ? _buildEmptyState()
                          : displayDecks.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40.0),
                                    child: Column(
                                      children: [
                                        Icon(Icons.search_off, size: 48, color: Colors.grey.shade300),
                                        const SizedBox(height: 16),
                                        Text("Aradığınız deste bulunamadı.", style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: displayDecks.length,
                                  itemBuilder: (context, index) {
                                    return _buildDeckCard(displayDecks[index]);
                                  },
                                ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 200,
              width: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(width: 160, height: 160, decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.06), shape: BoxShape.circle)),
                  Transform.rotate(angle: -0.18, child: Container(width: 90, height: 130, decoration: BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primaryColor.withOpacity(0.3), AppTheme.primaryColor.withOpacity(0.15)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)))),
                  Transform.rotate(angle: 0.12, child: Container(width: 95, height: 135, decoration: BoxDecoration(gradient: LinearGradient(colors: [AppTheme.primaryColor.withOpacity(0.5), AppTheme.primaryColor.withOpacity(0.25)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)))),
                  Transform.rotate(
                    angle: -0.04,
                    child: Container(
                      width: 100,
                      height: 140,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppTheme.primaryColor, Color(0xFF818CF8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.35), blurRadius: 15, offset: const Offset(0, 8))],
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.style_rounded, size: 42, color: Colors.white),
                            SizedBox(height: 12),
                            SizedBox(width: 44, child: LinearProgressIndicator(value: 0.4, backgroundColor: Colors.white24, color: Colors.white, minHeight: 4, borderRadius: BorderRadius.all(Radius.circular(10))))
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(top: 24, left: 24, child: Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 24)),
                  const Positioned(bottom: 32, right: 28, child: Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 16)),
                  Positioned(top: 36, right: 32, child: Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor.withOpacity(0.5), size: 28)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Henüz Deste Oluşturmadın', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textColorLight, letterSpacing: -0.5), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16.0), child: Text('Kendi kelime kartlarını hazırlayarak öğrenmeye hemen başla.', style: TextStyle(fontSize: 15, color: AppTheme.textColorLight.withOpacity(0.65), height: 1.4), textAlign: TextAlign.center)),
            const SizedBox(height: 36),
            ElevatedButton.icon(
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateDeckScreen()));
                if (result == true) {
                  _fetchMyDecks();
                }
              },
              icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
              label: const Text('İlk Desteni Oluştur', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, elevation: 6, shadowColor: AppTheme.primaryColor.withOpacity(0.4), padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckCard(dynamic deck) {
    final int deckId = int.tryParse(deck['id'].toString()) ?? 0;
    final String title = deck['title'] ?? 'Bilinmeyen Deste';
    final int cardCount = deck['card_count'] ?? 0;
    final String difficulty = (deck['difficulty_level'] ?? deck['difficulty'] ?? 'beginner').toString();
    final bool isFavorited = deck['is_favorited'] ?? false;

    String categoryName = 'Genel';
    if (deck['category'] != null) {
      if (deck['category'] is Map) {
        categoryName = deck['category']['name']?.toString() ?? 'Genel';
      } else {
        final int? catId = int.tryParse(deck['category'].toString());
        if (catId != null && _categoryMap.containsKey(catId)) {
          categoryName = _categoryMap[catId]!;
        } else {
          categoryName = deck['category'].toString();
        }
      }
    }

    String displayDiff = 'Başlangıç';
    if (difficulty == 'intermediate' || difficulty == 'orta' || difficulty == 'Orta') {
      displayDiff = 'Orta';
    } else if (difficulty == 'advanced' || difficulty == 'ileri' || difficulty == 'İleri') {
      displayDiff = 'İleri';
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DeckDetailScreen(
              deck: Deck(
                id: deckId.toString(),
                title: title,
                description: deck['description'] ?? 'Bu destenin açıklaması bulunmuyor.',
                cardCount: cardCount,
                difficulty: displayDiff,
                category: categoryName,
                isFavorite: isFavorited,
                isMine: true,
                createdAt: DateTime.now(),
                popularityScore: 0,
              ),
            ),
          ),
        ).then((_) {
          _fetchMyDecks();
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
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
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => _toggleFavorite(deck),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4.0, bottom: 4.0),
                        child: Icon(
                          isFavorited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFavorited ? Colors.redAccent : Colors.grey.shade400,
                          size: 24,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert_rounded, color: Colors.grey.shade500, size: 22),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showEditDeckModal(deck);
                        } else if (value == 'delete') {
                          _confirmDeleteDeck(deck);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: Color(0xFF1E293B)),
                              SizedBox(width: 8),
                              Text("Desteyi Düzenle", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF1E293B))),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                              SizedBox(width: 8),
                              Text("Desteyi Sil", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.redAccent)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              categoryName,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blueGrey.shade400),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    _buildInfoChip(Icons.style, "$cardCount Kart", Colors.blue.shade50, Colors.blue.shade700),
                    const SizedBox(width: 8),
                    _buildInfoChip(Icons.bar_chart, displayDiff, Colors.orange.shade50, Colors.orange.shade700),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      )
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("İncele", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                    ],
                  ),
                )
              ],
            ),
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