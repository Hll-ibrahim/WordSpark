import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../core/api_constants.dart';
import 'login_screen.dart';
import '/widgets/edit_profile_dialog.dart';
import 'change_password_screen.dart';
import 'settings_screen.dart'; 

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('İlerleme')), body: const Center(child: Text('Detaylı grafikler gelecek.')));
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;

  String _displayName = 'Kullanıcı';
  String _username = '';
  String _email = 'Yükleniyor...'; 
  String _firstName = '';
  String _lastName = '';
  String? _profileImageUrl; 

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    try {
      final profile = await AuthService().getProfile();
      if (mounted) {
        setState(() {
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
          _isLoading = false; 
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Çıkış Yap'),
          content: const Text('Hesabınızdan çıkış yapmak istediğinize emin misiniz?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('İptal', style: TextStyle(color: Colors.grey))),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext); 
                await AuthService().logout(); 
                if (mounted) {
                  Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
                }
              },
              child: const Text('Çıkış Yap', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      backgroundColor: scaffoldColor, 
      appBar: AppBar(
        title: Text('Profilim', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 24),
                  
                  _buildNavigationCard(
                    title: 'İlerleme ve İstatistikler',
                    subtitle: 'Çalışma verilerini ve grafiklerini gör',
                    icon: Icons.insights_rounded,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProgressScreen())),
                  ),
                  const SizedBox(height: 12),
                  
                  _buildNavigationCard(
                    title: 'Uygulama Ayarları',
                    subtitle: 'Uygulama, dil ve bildirim tercihleri',
                    icon: Icons.settings_rounded,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen())),
                  ),
                  const SizedBox(height: 24),

                  _buildSectionTitle('Çalışma Takvimi'),
                  _buildStandardCalendar(),
                  const SizedBox(height: 24),

                  _buildActionLink('Şifreyi Değiştir', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordScreen()))),
                  _buildActionLink('Hesaptan Çıkış Yap', isDestructive: true, onTap: () => showLogoutDialog(context)),
                  const SizedBox(height: 60),
                ],
              ),
            ),
    );
  }

  String _getFullImageUrl(String url) {
    if (url.startsWith('http')) return url;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${ApiConstants.hostUrl}$url?v=$timestamp';
  }
Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16), 
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () {
              if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FullScreenImagePage(
                      imageUrl: _getFullImageUrl(_profileImageUrl!),
                    ),
                  ),
                );
              }
            },
            child: CircleAvatar(
              radius: 40,
              backgroundColor: const Color(0xFFE5E7EB),
              backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                  ? NetworkImage(_getFullImageUrl(_profileImageUrl!))
                  : null,
              child: _profileImageUrl == null || _profileImageUrl!.isEmpty
                  ? const Icon(Icons.person, size: 40, color: Colors.black54)
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          
          Text(
            _displayName, 
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            _email, 
            style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          
          OutlinedButton(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EditProfileScreen(
                    currentUsername: _username, 
                    currentFirstName: _firstName,
                    currentLastName: _lastName,
                    currentProfileImageUrl: _profileImageUrl,
                  ),
                ),
              );
              
              if (result != null) {
                setState(() => _isLoading = true);
                final isSuccess = await AuthService().updateProfile(
                  username: result['username'] ?? '',
                  firstName: result['first_name'] ?? '',
                  lastName: result['last_name'] ?? '',
                  imageFile: result['avatar'], 
                );

                if (isSuccess) {
                  await _fetchProfile(); 
                } else {
                  setState(() => _isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil güncellenemedi!')));
                }
              }
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12), // Butonu biraz daha dolgun yaptık
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), // Daha yuvarlak hatlar
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: Text('Profili Düzenle', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
  Widget _buildNavigationCard({required String title, required String subtitle, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor, 
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6, offset: const Offset(0, 2))],
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.1), 
                borderRadius: BorderRadius.circular(12)
              ),
              child: Icon(icon, color: const Color(0xFF6366F1), size: 24), 
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.6))),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardCalendar() {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    final firstDayOffset = DateTime(now.year, now.month, 1).weekday - 1; 
    
    final List<int> studyDays = [2, 5, 6, now.day];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_getMonthName(now.month)} ${now.year}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Row(
                children: [
                  Icon(Icons.local_fire_department, color: Colors.orange, size: 18),
                  SizedBox(width: 4),
                  Text('1 Gün Serisi', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                ],
              )
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz']
                .map((d) => Text(d, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)))
                .toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.2,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: daysInMonth + firstDayOffset,
            itemBuilder: (context, index) {
              if (index < firstDayOffset) return const SizedBox(); 
              int day = index - firstDayOffset + 1;
              bool isStudied = studyDays.contains(day);
              bool isToday = day == now.day;
              
              return Container(
                decoration: BoxDecoration(
                  color: isStudied ? const Color(0xFF6366F1).withOpacity(0.2) : Colors.transparent, 
                  borderRadius: BorderRadius.circular(8),
                  border: isToday ? Border.all(color: Colors.grey.withOpacity(0.5), width: 1.5) : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  day.toString(),
                  style: TextStyle(
                    fontWeight: isStudied || isToday ? FontWeight.bold : FontWeight.normal,
                    color: isStudied ? const Color(0xFF6366F1) : Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  String _getMonthName(int month) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return months[month - 1];
  }

  Widget _buildSectionTitle(String title) {
    return Padding(padding: const EdgeInsets.only(bottom: 12.0, left: 4.0), child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)));
  }

  Widget _buildActionLink(String text, {bool isDestructive = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 14.0),
        child: Row(
          children: [
            Text(text, style: TextStyle(fontSize: 15, fontWeight: isDestructive ? FontWeight.bold : FontWeight.w600, color: isDestructive ? Colors.red : Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.8))),
            const Spacer(),
            if (!isDestructive) Icon(Icons.arrow_forward_ios, size: 14, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.4)),
          ],
        ),
      ),
    );
  }
}
class FullScreenImagePage extends StatelessWidget {
  final String imageUrl;

  const FullScreenImagePage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, 
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}