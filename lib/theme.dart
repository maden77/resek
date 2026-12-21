import 'package:flutter/material.dart';

/// Palet & tema gelap "Garda Security" (navy + aksen teal).
class GuardColors {
  static const Color bg = Color(0xFF0B1220);
  static const Color card = Color(0xFF151F33);
  static const Color cardAlt = Color(0xFF1C2942);
  static const Color divider = Color(0xFF2A3A5C);
  static const Color textPrimary = Color(0xFFEAF1FB);
  static const Color textSecondary = Color(0xFF9DB2D0);
  static const Color accent = Color(0xFF2DD4BF);
  static const Color accentDark = Color(0xFF0E9488);
  static const Color safe = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFF87171);
  static const Color info = Color(0xFF60A5FA);
}

class GuardTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: GuardColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: GuardColors.accent,
          brightness: Brightness.dark,
          surface: GuardColors.card,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: GuardColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        cardTheme: CardThemeData(
          color: GuardColors.card,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          margin: EdgeInsets.zero,
        ),
        listTileTheme: ListTileThemeData(iconColor: GuardColors.accent),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
              color: GuardColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800),
          titleLarge: TextStyle(
              color: GuardColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700),
          titleMedium: TextStyle(
              color: GuardColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600),
          bodyMedium: TextStyle(color: GuardColors.textSecondary, fontSize: 13.5),
          bodySmall: TextStyle(color: GuardColors.textSecondary, fontSize: 12),
        ),
        splashColor: GuardColors.accent.withValues(alpha: 0.12),
      );
}
