import 'package:flutter/material.dart';

/// AppTheme centralizes the visual design system for the DSA Learning App.
/// Keeping colors and styles in one place makes it easy to update the look
/// of the entire app without editing individual screens.
/// Centralized Material 3 light & dark theming plus context-aware color helpers
/// so screens can support Dark Mode without clashing hardcoded light surfaces.
class AppTheme {
  // Brand & Light Palette (keep your original hex values here if slightly different)
  static const Color primaryPurple = Color(0xFF6C4FD4);
  static const Color softPurple = Color(0xFFEDE8FF);
  static const Color backgroundLight = Color(0xFFF7F6FC);
  static const Color textDark = Color(0xFF1E1B2E);
  static const Color textGrey = Color(0xFF6B6580);

  // Dark Palette (matches the existing dark code editor #1E1B2E)
  static const Color darkBackground = Color(0xFF12101B);
  static const Color darkSurface = Color(0xFF1E1B2E);
  static const Color darkSoftPurple = Color(0xFF2D2745);
  static const Color darkAccent = Color(0xFFB39DFF);
  static const Color darkTextPrimary = Color(0xFFF1EEFF);
  static const Color darkTextSecondary = Color(0xFFB0A8C8);
  static const Color darkBorder = Color(0xFF332D4A);

  /// Listened to by MaterialApp in `main.dart` and updated by ProgressProvider.
  static final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  // ==================== ADAPTIVE HELPERS ====================

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgColor(BuildContext context) =>
      isDark(context) ? darkBackground : backgroundLight;

  static Color cardColor(BuildContext context) =>
      isDark(context) ? darkSurface : Colors.white;

  static Color softAccent(BuildContext context) =>
      isDark(context) ? darkSoftPurple : softPurple;

  static Color accent(BuildContext context) =>
      isDark(context) ? darkAccent : primaryPurple;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textDark;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textGrey;

  static Color borderColor(BuildContext context) =>
      isDark(context) ? darkBorder : Colors.grey.shade200;

  // ==================== THEMES ====================

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryPurple,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarThemeData(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryPurple,
        unselectedLabelColor: textGrey,
        indicatorColor: primaryPurple,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: softPurple,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryPurple, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryPurple,
      brightness: Brightness.dark,
    ).copyWith(
      primary: darkAccent,
      onPrimary: const Color(0xFF1A142D),
      primaryContainer: darkSoftPurple,
      onPrimaryContainer: darkTextPrimary,
      surface: darkSurface,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      outlineVariant: darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: const AppBarThemeData(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: darkAccent,
        unselectedLabelColor: darkTextSecondary,
        indicatorColor: darkAccent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: darkSurface,
        indicatorColor: darkSoftPurple,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkAccent, width: 1.5),
        ),
      ),
    );
  }
}