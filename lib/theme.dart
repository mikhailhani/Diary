import 'package:material_ui/material_ui.dart';

import 'pixel_ui.dart';

// ألوان غابة ليلية.
const bg = Color(0xFF0B130E);
const surface = Color(0xFF15241B);
const paper = Color(0xFF101D15);
const accent = Color(0xFF9CCB6B); // ورق الشجر
const moss = Color(0xFF3F6B40);
const firefly = Color(0xFFF2D675);
const muted = Color(0xFF95AC98);
const ink = Color(0xFFEEF3E2);

/// ألوان القلم والنص.
const palette = <Color>[
  ink,
  accent,
  Color(0xFF4FBF8B), // سرخس
  firefly,
  Color(0xFFE8995A), // أوراق الخريف
  Color(0xFFE0657A), // توت بري
  Color(0xFFD993C7), // زهرة
  Color(0xFFB69AE8), // بنفسجي
  Color(0xFF78C6E0), // جدول ماء
  Color(0xFFB58A62), // لحاء
  Color(0xFF000000),
];

ThemeData buildTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    // النصوص الأساسية تستخدم خط النظام لتشكيل عربي أوضح؛ البيكسل للعناوين والزخرفة.
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 19),
      bodyMedium: TextStyle(fontSize: 18),
      bodySmall: TextStyle(fontSize: 15),
      labelLarge: TextStyle(fontSize: 17),
    ),
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.dark(
      primary: accent,
      secondary: firefly,
      surface: surface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      titleTextStyle: pixelText(24),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: const PixelBorder(),
      titleTextStyle: pixelText(24, color: firefly),
      contentTextStyle: pixelText(19),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      shape: const PixelBorder(),
      labelTextStyle: WidgetStatePropertyAll(pixelText(19)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surface,
      contentTextStyle: pixelText(18),
      behavior: SnackBarBehavior.floating,
      shape: const PixelBorder(),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: surface,
      selectedColor: moss,
      shape: PixelBorder(step: 3),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: bg,
      shape: const PixelBorder(side: BorderSide(color: firefly, width: 2)),
      extendedTextStyle: pixelText(20, color: bg),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const PixelBorder(side: BorderSide.none, step: 3),
        textStyle: pixelText(18),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

