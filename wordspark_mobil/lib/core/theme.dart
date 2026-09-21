import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF696CFF); 
  static const Color backgroundColorLight = Color(0xFFF5F5F9); 
  static const Color cardColorLight = Colors.white;
  static const Color textColorLight = Color(0xFF566A7F);

  static const Color backgroundColorDark = Color(0xFF232333);
  static const Color cardColorDark = Color(0xFF2B2C40);
  static const Color textColorDark = Color(0xFFCBCBE2);
  static const Color borderColorDark = Color(0xFF444564);

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorLight,
      fontFamily: 'Public Sans', 
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundColorLight,
        elevation: 0,
        iconTheme: IconThemeData(color: textColorLight),
        titleTextStyle: TextStyle(color: textColorLight, fontSize: 22, fontWeight: FontWeight.bold),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardThemeData(
        color: cardColorLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8), 
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
    );
  }

}