import 'package:flutter/material.dart';

final ThemeData myTheme = ThemeData(
  primaryColor: const Color(0xFFE36EA8), // Deep Purple
  hintColor: const Color(0xFFFFC107), // Amber
  scaffoldBackgroundColor: const Color(0xFFF5F5F5), // Light Gray
  cardColor: const Color(0xFFFFFFFF), // White
  appBarTheme: const AppBarTheme(
    color: Color(0xFFE36EA8),
    iconTheme: IconThemeData(color: Colors.white),
    titleTextStyle: TextStyle(
        color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
  ),
  textTheme: const TextTheme(
    displayLarge: TextStyle(
        color: Color(0xFF4A148C), fontSize: 32, fontWeight: FontWeight.bold),
    bodyLarge: TextStyle(color: Color(0xFF333333), fontSize: 16),
    bodyMedium: TextStyle(color: Color(0xFF666666), fontSize: 14),
  ),
  buttonTheme: ButtonThemeData(
    buttonColor: const Color(0xFFFFC107),
    textTheme: ButtonTextTheme.primary,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  iconTheme: const IconThemeData(color: Color(0xFFE36EA8)),
  colorScheme: ColorScheme.fromSwatch(
    primarySwatch: Colors.teal,
    accentColor: const Color(0xFFFFC107),
    backgroundColor: const Color(0xFFF5F5F5),
    cardColor: const Color(0xFFFFFFFF),
    errorColor: const Color(0xFFD32F2F),
  ).copyWith(
    secondary: const Color(0xFFFFC107),
  ),
);
