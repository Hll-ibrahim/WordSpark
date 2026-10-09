// lib/screens/create_deck_screen.dart
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart'; // Kendi yazdığın CardService'ini import et

class CreateDeckScreen extends StatefulWidget {
  const CreateDeckScreen({super.key});

  @override
  State<CreateDeckScreen> createState() => _CreateDeckScreenState();
}

class _CreateDeckScreenState extends State<CreateDeckScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  
  // Backend'e gidecek değişkenler
  int? _selectedCategory; 
  String _selectedLevel = 'beginner'; 
  String _visibility = 'public'; 

  bool _isLoading = false;
  bool _isCategoriesLoading = true;

  // Dinamik kategoriler buraya yüklenecek
  Map<int, String> _categories = {};

  final Map<String, String> _levels = {
    'beginner': 'Başlangıç',
    'intermediate': 'Orta',
    'advanced': 'İleri',
  };

  @override
  void initState() {
    super.initState();
    _fetchCategories(); 
  }

  // API'den Kategorileri Çekme Fonksiyonu
  Future<void> _fetchCategories() async {
    try {
      final List<dynamic>? categoriesList = await CardService().getCategories();
      
      setState(() {
        if (categoriesList != null && categoriesList.isNotEmpty) {
          _categories = {
            for (var item in categoriesList) item['id'] as int: item['name'].toString()
          };
          _selectedCategory = _categories.keys.first;
        } else {
          // Yedek plan (Backend henüz admin tarafından doldurulmadıysa)
          _categories = {
            1: 'Genel İngilizce',
            2: 'YDS Hazırlık',
            3: 'TOEFL / IELTS',
            4: 'İş İngilizcesi',
          };
          _selectedCategory = 1;
        }
        _isCategoriesLoading = false;
      });
    } catch (e) {
      setState(() {
        _categories = {
          1: 'Genel İngilizce',
          2: 'YDS Hazırlık',
          3: 'TOEFL / IELTS',
          4: 'İş İngilizcesi',
        };
        _selectedCategory = 1;
        _isCategoriesLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // GERÇEK KAYIT FONSİYONU
  Future<void> _saveDeck() async {
    if (_formKey.currentState!.validate() && _selectedCategory != null) {
      setState(() => _isLoading = true);

      final deckData = {
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'category': _selectedCategory, 
        'difficulty_level': _selectedLevel,
        'visibility': _visibility,
      };
      final result = await CardService().createDeck(deckData);

      setState(() => _isLoading = false);

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Deste başarıyla oluşturuldu!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Deste oluşturulurken bir hata oluştu.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

 @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Yeni Deste', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.textColorLight),
      ),
      body: SafeArea(
        bottom: true, 
        child: _isCategoriesLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
            : GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColorLight,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03), 
                          blurRadius: 10, 
                          offset: const Offset(0, 4)
                        )
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Deste Adı'),
                          _buildTextField(_titleController, isRequired: true),
                          
                          const SizedBox(height: 20),
                          _buildLabel('Açıklama'),
                          _buildTextField(_descController, maxLines: 2),
                          
                          const SizedBox(height: 20),
                          _buildLabel('Kategori'),
                          _buildDropdown<int>(
                            _selectedCategory!,
                            _categories,
                            (val) => setState(() => _selectedCategory = val),
                          ),
                          
                          const SizedBox(height: 20),
                          _buildLabel('Zorluk Seviyesi'),
                          _buildDropdown<String>(
                            _selectedLevel,
                            _levels,
                            (val) => setState(() => _selectedLevel = val!),
                          ),

                          const SizedBox(height: 32),
                          const Text('Kimler görebilir?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColorLight)),
                          const SizedBox(height: 12),
                          
                          _buildRadioOption(
                            title: 'Herkes (Public)',
                            subtitle: 'Desteniz diğer kullanıcılar tarafından bulunabilir.',
                            value: 'public',
                            groupValue: _visibility,
                          ),
                          const SizedBox(height: 12),
                          _buildRadioOption(
                            title: 'Sadece Ben (Private)',
                            subtitle: 'Desteniz yalnızca sizin kullanımınıza açıktır.',
                            value: 'private',
                            groupValue: _visibility,
                          ),
                        
                          const SizedBox(height: 40),
                        
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _saveDeck,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: AppTheme.primaryColor.withOpacity(0.4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text('Desteyi Oluştur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  // --- YARDIMCI METOTLAR ---

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textColorLight)),
    );
  }

  Widget _buildTextField(TextEditingController controller, {bool isRequired = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: AppTheme.textColorLight),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) return 'Bu alan zorunludur.';
        return null;
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.backgroundColorLight,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
      ),
    );
  }

  Widget _buildDropdown<T>(T currentValue, Map<T, String> items, ValueChanged<T?> onChanged) {
    return DropdownButtonFormField<T>(
      value: currentValue,
      style: const TextStyle(color: AppTheme.textColorLight),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.backgroundColorLight,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
      icon: const Icon(Icons.arrow_drop_down, color: AppTheme.textColorLight),
      items: items.entries.map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value))).toList(),
      onChanged: onChanged,
      dropdownColor: AppTheme.cardColorLight,
    );
  }

  Widget _buildRadioOption({required String title, required String subtitle, required String value, required String groupValue}) {
    return GestureDetector(
      onTap: () => setState(() => _visibility = value),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Radio<String>(
            value: value,
            groupValue: groupValue,
            onChanged: (val) => setState(() => _visibility = val!),
            activeColor: AppTheme.primaryColor,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textColorLight)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: AppTheme.textColorLight.withOpacity(0.7))),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}