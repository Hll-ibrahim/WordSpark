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

  // AÇIK TEMA
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorLight,
      fontFamily: 'Public Sans', 
      cardColor: cardColorLight,
      dividerColor: Colors.grey.shade200,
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
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textColorLight),
        bodyMedium: TextStyle(color: textColorLight),
      ),
    );
  }

  // KOYU TEMA
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorDark,
      fontFamily: 'Public Sans',
      cardColor: cardColorDark,
      dividerColor: borderColorDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundColorDark,
        elevation: 0,
        iconTheme: IconThemeData(color: textColorDark),
        titleTextStyle: TextStyle(color: textColorDark, fontSize: 22, fontWeight: FontWeight.bold),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: cardColorDark,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardThemeData(
        color: cardColorDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: borderColorDark),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textColorDark),
        bodyMedium: TextStyle(color: textColorDark),
      ),
    );
  }
}