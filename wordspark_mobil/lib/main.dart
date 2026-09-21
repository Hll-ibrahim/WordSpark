import 'package:flutter/material.dart';
import 'screens/login_screen.dart'; 

void main() {
  runApp(const WordSparkApp());
}

class WordSparkApp extends StatelessWidget {
  const WordSparkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WordSpark',
      debugShowCheckedModeBanner: false, 
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6366F1)),
        useMaterial3: true,
        fontFamily: 'Roboto', 
      ),
      home: const LoginScreen(),
    );
  }
}