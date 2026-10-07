import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'dashboard_screen.dart';
import 'learn_screen.dart';

class FavoritesPlaceholder extends StatelessWidget { const FavoritesPlaceholder({super.key}); @override Widget build(BuildContext context) => const Center(child: Text('Favoriler Gelecek')); }
class MyDecksPlaceholder extends StatelessWidget { const MyDecksPlaceholder({super.key}); @override Widget build(BuildContext context) => const Center(child: Text('Destelerim Gelecek')); }
class PremiumPlaceholder extends StatelessWidget { const PremiumPlaceholder({super.key}); @override Widget build(BuildContext context) => const Center(child: Text('Premium Gelecek')); }
class StatsPlaceholder extends StatelessWidget { const StatsPlaceholder({super.key}); @override Widget build(BuildContext context) => const Center(child: Text('İstatistikler Gelecek')); }

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const DashboardScreen(),
    const FavoritesPlaceholder(),
    const LearnScreen(), 
    const MyDecksPlaceholder(),
    const PremiumPlaceholder(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: const Text(
        'WordSpark',
        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 22),
      ),
      centerTitle: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColorLight,
      appBar: _currentIndex == 2 ? null : _buildAppBar(),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onItemTapped(2),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.style, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomAppBar(
      color: AppTheme.primaryColor.withValues(alpha: 0.15),
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      padding: EdgeInsets.zero,
      height: 65,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.home_filled),
          _buildNavItem(1, Icons.star_rounded),
          const SizedBox(width: 48), 
          _buildNavItem(3, Icons.menu_book_rounded), 
          _buildNavItem(4, Icons.workspace_premium_rounded), 
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: isSelected ? AppTheme.primaryColor : Colors.black87,
          size: 28,
        ),
      ),
    );
  }
}