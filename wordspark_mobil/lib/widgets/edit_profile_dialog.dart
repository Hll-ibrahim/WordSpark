import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; 

class EditProfileDialog extends StatefulWidget {
  final String currentUsername;
  final String currentFirstName;
  final String currentLastName;

  const EditProfileDialog({
    super.key,
    this.currentUsername = '',
    this.currentFirstName = '',
    this.currentLastName = '',
  });

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  late TextEditingController _usernameController;
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  
  XFile? _selectedImage; // 2. Seçilen fotoğrafı tutacak değişken

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.currentUsername);
    _firstNameController = TextEditingController(text: widget.currentFirstName);
    _lastNameController = TextEditingController(text: widget.currentLastName);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  // 3. Galeriden fotoğraf seçme fonksiyonu
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  void _saveChanges() {
    final updatedData = {
      'username': _usernameController.text,
      'first_name': _firstNameController.text,
      'last_name': _lastNameController.text,
      'avatar': _selectedImage, // 4. Fotoğrafı da güncellenen verilerle birlikte gönderiyoruz
    };
    Navigator.pop(context, updatedData);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profili Düzenle',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: textColor?.withOpacity(0.6)),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              _buildLabel('KULLANICI ADI', textColor),
              _buildTextField(_usernameController, theme),
              const SizedBox(height: 16),
              
              _buildLabel('AD', textColor),
              _buildTextField(_firstNameController, theme),
              const SizedBox(height: 16),
              
              _buildLabel('SOYAD', textColor),
              _buildTextField(_lastNameController, theme),
              const SizedBox(height: 16),
              
              _buildLabel('PROFİL FOTOĞRAFI', textColor),
              _buildPhotoPicker(theme, textColor), // 5. Tıklanabilir hale getirildi
              
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Vazgeç',
                      style: TextStyle(color: textColor?.withOpacity(0.6)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _saveChanges,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF696CFF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Değişiklikleri Kaydet'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, Color? color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color?.withOpacity(0.7),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, ThemeData theme) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: theme.textTheme.bodyLarge?.color),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF696CFF)),
        ),
        filled: true,
        fillColor: theme.scaffoldBackgroundColor,
      ),
    );
  }

  // 6. Fotoğraf seçme alanı InkWell ile tıklanabilir yapıldı ve seçilen dosya adı yazdırıldı
  Widget _buildPhotoPicker(ThemeData theme, Color? textColor) {
    return InkWell(
      onTap: _pickImage, // Tıklayınca galeri açılır
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(8),
          color: theme.scaffoldBackgroundColor,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: theme.dividerColor)),
              ),
              child: Text(
                'Dosya Seç',
                style: TextStyle(
                  color: textColor?.withOpacity(0.7),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  _selectedImage != null ? _selectedImage!.name : 'Dosya seçilmedi',
                  style: TextStyle(
                    color: _selectedImage != null 
                        ? textColor 
                        : textColor?.withOpacity(0.5),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}