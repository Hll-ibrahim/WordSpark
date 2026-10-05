import 'package:flutter/material.dart';
import '../main.dart'; 
import '../services/auth_service.dart';
import 'login_screen.dart';
import '../widgets/edit_profile_dialog.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;

  // Profil Bilgileri
  String _displayName = 'Kullanıcı';
  String _username = '';
  String _email = 'Yükleniyor...'; 
  String _firstName = '';
  String _lastName = '';
  String? _profileImageUrl; 

  // Kullanıcı Tercihleri ve Ayarlar
  String _learningLang = 'İngilizce';
  String _nativeLang = 'Türkçe';
  String _theme = 'Açık';
  String _studyReminders = 'ON';
  String _quizNotifications = 'ON';
  String _autoCardTransition = 'OFF';
  String _cardTransitionTime = '5 sn';
  String _shuffleCards = 'ON';
  String _soundEffects = 'ON';
  String _cardPronunciations = 'ON';

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  // --- API İSTEKLERİ (BACKEND HABERLEŞMESİ) ---
  
  // Açılışta profil ve ayar verilerini asenkron olarak çeker
  Future<void> _fetchSettings() async {
    try {
      final authService = AuthService();
      
      final settings = await authService.getSettings();
      final profile = await authService.getProfile();

      if (mounted) {
        setState(() {
          // Profil verilerini state'e aktar
          if (profile != null) {
            _firstName = profile['first_name'] ?? '';
            _lastName = profile['last_name'] ?? '';
            _email = profile['email'] ?? '';
            _username = profile['username'] ?? '';
            _profileImageUrl = profile['profile_image']; 
            
            if (_firstName.isNotEmpty || _lastName.isNotEmpty) {
              _displayName = '$_firstName $_lastName'.trim();
            } else if (_username.isNotEmpty) {
              _displayName = _username;
            }
          }
          
          // Ayar verilerini state'e aktar
          if (settings != null) {
            String backendTheme = settings['theme'] ?? 'light';
            _theme = (backendTheme == 'light') ? 'Açık' : 'Koyu'; 
            
            bool reminders = settings['study_reminders'] ?? false;
            _studyReminders = reminders ? 'ON' : 'OFF';

            bool quizNotif = settings['quiz_notifications'] ?? false;
            _quizNotifications = quizNotif ? 'ON' : 'OFF';
          }
          
          _isLoading = false; 
        });
      }
    } catch (e) {
      debugPrint("Veriler yüklenirken hata: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Değişen ayarları anlık olarak backend'e iletir
  Future<void> _updateBackendSettings({
    String? theme,
    bool? studyReminders,
    bool? quizNotifications,
    int? transitionDuration,
  }) async {
    final authService = AuthService();
    await authService.updateSettings(
      theme: theme,
      studyReminders: studyReminders,
      quizNotifications: quizNotifications,
      transitionDuration: transitionDuration,
    );
  }

  // --- YARDIMCI FONKSİYONLAR (HELPERS) ---

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bu özellik yakında eklenecektir.'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  // ÇIKIŞ YAPMA UYARI PENCERESİ VE İŞLEMİ
  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Çıkış Yap'),
          content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext); 
                
                // Asıl çıkış işlemini (token silmeyi) başlat
                final authService = AuthService();
                await authService.logout(); 
                
                // Kullanıcıyı Login sayfasına yönlendir ve geçmiş sayfaları sil
                if (mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (Route<dynamic> route) => false,
                  );
                }
              },
              child: const Text('Çıkış Yap', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  // --- ANA ARAYÜZ (UI BUILDER) ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, 
      appBar: AppBar(
        title: Text(
          'Profil ve Ayarlar',
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyLarge?.color, 
            fontWeight: FontWeight.bold
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false, 
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Üst Profil Kartı
                  _buildProfileCard(),
                  const SizedBox(height: 24),
                  
                  // Dil Ayarları Blok
                  _buildSettingsCard([
                    _buildDropdownRow('Öğrenme Dili', _learningLang, ['İngilizce'], (val) {
                      setState(() => _learningLang = val!);
                    }),
                    _buildDivider(),
                    _buildDropdownRow('Ana Dil', _nativeLang, ['Türkçe', 'İngilizce'], (val) {
                      setState(() => _nativeLang = val!);
                    }),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Görünüm'),
                  _buildSettingsCard([
                    _buildDropdownRow('Tema', _theme, ['Açık', 'Koyu'], (val) {
                      setState(() => _theme = val!);
                      
                      WordSparkApp.setAppTheme(
                        context, 
                        val == 'Koyu' ? ThemeMode.dark : ThemeMode.light
                      );

                      _updateBackendSettings(theme: val == 'Koyu' ? 'dark' : 'light');
                    }),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Bildirimler'),
                  _buildSettingsCard([
                    _buildDropdownRow('Çalışma Hatırlatıcıları', _studyReminders, ['ON', 'OFF'], (val) {
                      setState(() => _studyReminders = val!);
                      _updateBackendSettings(studyReminders: val == 'ON');
                    }),
                    _buildDivider(),
                    _buildDropdownRow('Quiz Bildirimleri', _quizNotifications, ['ON', 'OFF'], (val) {
                      setState(() => _quizNotifications = val!);
                      _updateBackendSettings(quizNotifications: val == 'ON');
                    }),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Çalışma Ayarları'),
                  _buildSettingsCard([
                    _buildDropdownRow('Otomatik Kart Geçişi', _autoCardTransition, ['ON', 'OFF'], (val) {
                      setState(() => _autoCardTransition = val!);
                    }),
                    _buildDivider(),
                    _buildDropdownRow('Kart Geçiş Süresi', _cardTransitionTime, ['3 sn', '5 sn', '10 sn'], (val) {
                      setState(() => _cardTransitionTime = val!);
                      int duration = int.parse(val!.split(' ')[0]);
                      _updateBackendSettings(transitionDuration: duration);
                    }),
                    _buildDivider(),
                    _buildDropdownRow('Kartları Karıştır', _shuffleCards, ['ON', 'OFF'], (val) {
                      setState(() => _shuffleCards = val!);
                    }),
                  ]),
                  const SizedBox(height: 24),

                  _buildSectionTitle('Ses'),
                  _buildSettingsCard([
                    _buildDropdownRow('Ses Efektleri', _soundEffects, ['ON', 'OFF'], (val) {
                      setState(() => _soundEffects = val!);
                    }),
                    _buildDivider(),
                    _buildDropdownRow('Kart Telaffuzları', _cardPronunciations, ['ON', 'OFF'], (val) {
                      setState(() => _cardPronunciations = val!);
                    }),
                  ]),
                  const SizedBox(height: 32),

                  _buildActionLink(
                    'Şifreyi Değiştir', 
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
                      );
                    }
                  ),
                  _buildActionLink(
                    'Hesaptan Çıkış Yap',
                    isDestructive: true,
                    onTap: () => showLogoutDialog(context), 
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  // --- WIDGET BİLEŞENLERİ  ---
  String _getFullImageUrl(String url) {
    if (url.startsWith('http')) return url;
    return 'http://127.0.0.1:8000$url';
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: const Color(0xFFE5E7EB),
                backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                    ? NetworkImage(_getFullImageUrl(_profileImageUrl!))
                    : null,
                child: _profileImageUrl == null || _profileImageUrl!.isEmpty
                    ? const Icon(Icons.person, size: 36, color: Colors.black54)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_displayName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
                    const SizedBox(height: 4),
                    Text(_email, style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditProfileScreen(
                      currentUsername: _username, 
                      currentFirstName: _firstName,
                      currentLastName: _lastName,
                    ),
                  ),
                );
                
                if (result != null) {
                  setState(() {
                    _isLoading = true; 
                  });
                  final authService = AuthService();
                  await authService.updateProfile(
                    username: _username,
                    firstName: _firstName,
                    lastName: _lastName,

                  final authService = AuthService();
                  final isSuccess = await authService.updateProfile(
                    username: result['username'] ?? '',
                    firstName: result['first_name'] ?? '',
                    lastName: result['last_name'] ?? '',
                    imageFile: result['avatar'], 
                  );

                  if (isSuccess) {
                    await _fetchSettings(); 
                  } else {
                    setState(() {
                      _isLoading = false;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profil güncellenemedi!')),
                    );
                  }
                }
              },
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Text('Profili Düzenle', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        title, 
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDropdownRow(String title, String currentValue, List<String> options, ValueChanged<String?> onChanged) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 14, color: textColor)),
          DropdownButton<String>(
            value: currentValue,
            icon: Icon(Icons.arrow_drop_down, size: 20, color: textColor?.withOpacity(0.6)),
            dropdownColor: Theme.of(context).cardColor,
            elevation: 16,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
            underline: const SizedBox(), 
            onChanged: onChanged,
            items: options.map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor.withOpacity(0.2));
  }

  Widget _buildActionLink(String text, {bool isDestructive = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12.0),
        child: Row(
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isDestructive ? FontWeight.bold : FontWeight.w500,
                color: isDestructive ? Colors.red : Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7),
              ),
            ),
            const SizedBox(width: 4),
            if (!isDestructive) Icon(Icons.arrow_forward, size: 16, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}