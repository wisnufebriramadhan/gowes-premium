import 'package:flutter/material.dart';

/// Palet warna "premium" untuk aplikasi gowes.
class AppColors {
  const AppColors._();

  static const Color lime = Color(0xFFCBF73F);
  static const Color ink = Color(0xFF0A0C0F);
  static const Color inkSoft = Color(0xFF14181D);
  static const Color inkRaised = Color(0xFF1B2129);
  static const Color mist = Color(0xFFF5F7F2);
  static const Color orange = Color(0xFFFF7A45);
  static const Color sky = Color(0xFF53B7FF);
}

class AppTheme {
  const AppTheme._();

  static const double radius = 22;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.lime,
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF5F8A00),
      onPrimary: Colors.white,
      secondary: AppColors.orange,
      surface: Colors.white,
      surfaceContainer: const Color(0xFFEDF0E8),
    );
    return _base(scheme, Brightness.light);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.lime,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.lime,
      onPrimary: AppColors.ink,
      secondary: AppColors.orange,
      surface: AppColors.inkSoft,
      surfaceContainer: AppColors.inkRaised,
    );
    return _base(scheme, Brightness.dark);
  }

  static ThemeData _base(ColorScheme scheme, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.ink : AppColors.mist,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? AppColors.lime : scheme.primary,
          foregroundColor: isDark ? AppColors.ink : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.inkSoft : Colors.white,
        indicatorColor: (isDark ? AppColors.lime : scheme.primary).withValues(alpha: 0.18),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// Warna aksen utama sesuai mode terang/gelap.
Color accentColor(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Theme.of(context).brightness == Brightness.dark ? AppColors.lime : scheme.primary;
}
