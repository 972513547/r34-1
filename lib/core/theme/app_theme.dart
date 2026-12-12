import 'package:flutter/material.dart';

class AppTheme {
  static const Color bg = Color(0xFF0E0E10);
  static const Color surface = Color(0xFF1A1A1F);
  static const Color card = Color(0xFF22222A);
  static const Color accent = Color(0xFFE11D48);
  static const Color accentSoft = Color(0xFFFF4D6D);
  static const Color text = Color(0xFFF4F4F5);
  static const Color muted = Color(0xFFA1A1AA);

  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accentSoft,
        surface: surface,
        error: Color(0xFFEF4444),
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: text,
        displayColor: text,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        centerTitle: false,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: accent,
        labelStyle: const TextStyle(color: text, fontSize: 12),
        secondaryLabelStyle: const TextStyle(color: text, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: accentSoft,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardTheme(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
      ),
    );
  }
}
