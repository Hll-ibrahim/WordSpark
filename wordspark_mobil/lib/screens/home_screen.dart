import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('WordSpark', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6366F1),
        elevation: 0,
      ),
      body: const Center(
        child: Text(
          'Hoş Geldin!\nDestelerin buraya yüklenecek.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, color: Color(0xFF2B3648)),
        ),
      ),
    );
  }
}