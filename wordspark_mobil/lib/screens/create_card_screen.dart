import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/card_service.dart';

class CreateCardScreen extends StatefulWidget {
  final String deckId; 

  const CreateCardScreen({super.key, required this.deckId});

  @override
  State<CreateCardScreen> createState() => _CreateCardScreenState();
}

class _CreateCardScreenState extends State<CreateCardScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _frontController = TextEditingController();
  final TextEditingController _backController = TextEditingController();
  final TextEditingController _exampleController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _exampleController.dispose();
    _tagController.dispose();
    super.dispose();
  }

Future<void> _saveCard() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        print("FORMDAN GELEN DECK ID: '${widget.deckId}'");
        
        int parsedDeckId = int.parse(widget.deckId);

        final cardData = {
          'deck': parsedDeckId, 
          'front': _frontController.text.trim(),
          'back': _backController.text.trim(),
          'example_sentence': _exampleController.text.trim(),
          'tag': _tagController.text.trim(),
        };

        final result = await CardService().createCard(cardData);

        setState(() => _isLoading = false);

        if (result != null) {
          _frontController.clear();
          _backController.clear();
          _exampleController.clear();
          _tagController.clear();
          
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Kart başarıyla eklendi!'), backgroundColor: Colors.green),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Kart eklenirken bir hata oluştu.'), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        setState(() => _isLoading = false);
        print("PARSE HATASI (ID rakam değil): $e"); // EĞER ID HATALIYSA BURASI ÇALIŞACAK
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Sistem Hatası: Destenin IDsi geçersiz.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColorLight,
      appBar: AppBar(
        title: const Text('Yeni Kelime Ekle', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.textColorLight),
      ),
      body: SafeArea(
        bottom: true,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ön Yüz Alanı
                    _buildLabel('Ön Yüz *'),
                    _buildTextField(_frontController, isRequired: true, hint: 'İngilizce kelime...'),
                    const SizedBox(height: 20),
                    
                    // Arka Yüz Alanı
                    _buildLabel('Arka Yüz  *'),
                    _buildTextField(_backController, isRequired: true, hint: 'Türkçe anlam...'),
                    const SizedBox(height: 20),
                    
                    // Örnek Cümle Alanı
                    _buildLabel('Örnek Cümle'),
                    _buildTextField(_exampleController, maxLines: 3, hint: 'Kelimenin içinde geçtiği bir cümle yazın...'),
                    const SizedBox(height: 20),
                    
                    // Etiket Alanı
                    _buildLabel('Etiket '),
                    _buildTextField(_tagController, hint: 'Örn: Meyve,Fiil vb.'),

                    const SizedBox(height: 40),

                    // Kart Kaydetme Butonu
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveCard,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: AppTheme.primaryColor.withOpacity(0.4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _isLoading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(width: 8),
                                  Text('Kartı Kaydet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Desteye Dönüş Butonu
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade600,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('İşim Bitti, Desteye Dön', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Yardımcı Form Metotları ---

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textColorLight)),
    );
  }

  Widget _buildTextField(TextEditingController controller, {bool isRequired = false, int maxLines = 1, String? hint}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: AppTheme.textColorLight),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) return 'Bu alan boş bırakılamaz.';
        return null;
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        filled: true,
        fillColor: AppTheme.backgroundColorLight,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
      ),
    );
  }
}