import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../main.dart'; 

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = true;

  Map<String, dynamic> _settingsData = {};

  final Map<String, String> _themeOptions = {'light': 'Açık', 'dark': 'Koyu'};
  final Map<bool, String> _toggleOptions = {true: 'AÇIK', false: 'KAPALI'};
  final Map<int, String> _durationOptions = {3: '3 Saniye', 5: '5 Saniye', 10: '10 Saniye'};

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  Future<void> _fetchSettings() async {
    try {
      final settings = await AuthService().getSettings();
      if (mounted) {
        setState(() {
          if (settings != null) {
            _settingsData = Map<String, dynamic>.from(settings);
          }
          _isLoading = false; 
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    setState(() {
      _settingsData[key] = value;
    });
    if (key == 'theme') {
      WordSparkApp.setAppTheme(context, value == 'dark' ? ThemeMode.dark : ThemeMode.light);
    }

    try {
      await AuthService().updateSettings(
        theme: _settingsData['theme'],
        studyReminders: _settingsData['study_reminders'],
        quizNotifications: _settingsData['quiz_notifications'],
        autoCardTransition: _settingsData['auto_card_transition'],
        transitionDuration: _settingsData['transition_duration'],
        shuffleCards: _settingsData['shuffle_cards'],
        soundEffects: _settingsData['sound_effects'],
        pronunciations: _settingsData['pronunciations'],
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ayar kaydedilemedi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Scaffold(
      backgroundColor: scaffoldColor,
      appBar: AppBar(
        title: Text('Ayarlar', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // --- GÖRÜNÜM ---
                  _buildSectionTitle('Görünüm'),
                  _buildSettingsCard([
                    _buildDropdownRow(
                      title: 'Tema',
                      currentValue: _settingsData['theme'] ?? 'light',
                      options: _themeOptions,
                      onChanged: (val) => _updateSetting('theme', val),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // --- BİLDİRİMLER ---
                  _buildSectionTitle('Bildirimler'),
                  _buildSettingsCard([
                    _buildDropdownRow(
                      title: 'Çalışma Hatırlatıcıları',
                      currentValue: _settingsData['study_reminders'] ?? true,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('study_reminders', val),
                    ),
                    _buildDivider(),
                    _buildDropdownRow(
                      title: 'Quiz Bildirimleri',
                      currentValue: _settingsData['quiz_notifications'] ?? true,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('quiz_notifications', val),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // --- ÇALIŞMA AYARLARI ---
                  _buildSectionTitle('Çalışma Ayarları'),
                  _buildSettingsCard([
                    _buildDropdownRow(
                      title: 'Otomatik Kart Geçişi',
                      currentValue: _settingsData['auto_card_transition'] ?? false,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('auto_card_transition', val),
                    ),
                    _buildDivider(),
                    _buildDropdownRow(
                      title: 'Geçiş Süresi',
                      currentValue: _settingsData['transition_duration'] ?? 5,
                      options: _durationOptions,
                      onChanged: (val) => _updateSetting('transition_duration', val),
                    ),
                    _buildDivider(),
                    _buildDropdownRow(
                      title: 'Kartları Karıştır',
                      currentValue: _settingsData['shuffle_cards'] ?? true,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('shuffle_cards', val),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // --- SES ---
                  _buildSectionTitle('Ses'),
                  _buildSettingsCard([
                    _buildDropdownRow(
                      title: 'Ses Efektleri',
                      currentValue: _settingsData['sound_effects'] ?? true,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('sound_effects', val),
                    ),
                    _buildDivider(),
                    _buildDropdownRow(
                      title: 'Telaffuzlar',
                      currentValue: _settingsData['pronunciations'] ?? true,
                      options: _toggleOptions,
                      onChanged: (val) => _updateSetting('pronunciations', val),
                    ),
                  ]),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  // --- UI YARDIMCI METOTLARI ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(children: children),
    );
  }

  // Jenerik Dropdown Row. Parametre olarak 'options' (value -> label) haritası alır.
  Widget _buildDropdownRow<T>({
    required String title,
    required T currentValue,
    required Map<T, String> options,
    required ValueChanged<T?> onChanged,
  }) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    
    // Güvenlik: Eğer currentValue options içinde yoksa ilk değeri al
    if (!options.containsKey(currentValue)) {
      currentValue = options.keys.first;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 14, color: textColor)),
          DropdownButton<T>(
            value: currentValue,
            icon: Icon(Icons.arrow_drop_down, size: 20, color: textColor?.withOpacity(0.6)),
            dropdownColor: Theme.of(context).cardColor,
            elevation: 16,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
            underline: const SizedBox(), 
            onChanged: onChanged,
            items: options.entries.map<DropdownMenuItem<T>>((entry) {
              return DropdownMenuItem<T>(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() => Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor.withOpacity(0.1));
}