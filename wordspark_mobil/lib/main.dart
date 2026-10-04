import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'screens/main_layout.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() {
  runApp(const WordSparkApp());
}

class WordSparkApp extends StatefulWidget {
  const WordSparkApp({super.key});

  static void setAppTheme(BuildContext context, ThemeMode newTheme) {
    final state = context.findAncestorStateOfType<_WordSparkAppState>();
    state?.changeTheme(newTheme);
  }

  @override
  State<WordSparkApp> createState() => _WordSparkAppState();
}

class _WordSparkAppState extends State<WordSparkApp> {
  ThemeMode _themeMode = ThemeMode.light;
  late Future<String?> _initialAuthCheck; // Token'ı hafızada tutacak değişken

  void changeTheme(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
    });
  }

  @override
  void initState() {
    super.initState();
    // Giriş kontrolü SADECE uygulama ilk açıldığında 1 kez yapılır
    _initialAuthCheck = AuthService().getToken();
    _loadInitialTheme();
  }

  Future<void> _loadInitialTheme() async {
    final authService = AuthService();
    final settings = await authService.getSettings();
    if (settings != null && settings['theme'] == 'dark') {
      changeTheme(ThemeMode.dark);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WordSpark',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode, 
      home: FutureBuilder<String?>(
        future: _initialAuthCheck, 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }
          
          if (snapshot.hasData && snapshot.data != null) {
            return const MainLayout();
          }
          
          return const LoginScreen();
        },
      ),
    );
  }
}