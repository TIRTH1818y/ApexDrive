// lib/theme/app_theme.dart
// Modern, calm dark gaming theme for ApexDrive Universal Controller.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Core Surface & Text Hierarchy
  static const Color background = Color(0xFF0B0E14);
  static const Color surface = Color(0xFF121621);
  static const Color surfaceCard = Color(0xFF181D2B);
  static const Color surfaceElevated = Color(0xFF202738);

  // Default Brand Accent (Crisp Electric Cobalt)
  static const Color accent = Color(0xFF4F8BFF);
  static const Color accentDark = Color(0xFF2553B8);
  static const Color accentGlow = Color(0xFF7BA8FF);

  static const Color onAccent = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFFF4F6FA);
  static const Color textSecondary = Color(0xFF9EA8BD);
  static const Color textMuted = Color(0xFF647087);
  static const Color border = Color(0xFF262D40);
  static const Color borderAccent = Color(0xFF2E4370);

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color cyan = Color(0xFF22D3EE);

  // Control / Telemetry Semantic Colors
  static const Color throttleColor = Color(0xFF10B981);
  static const Color brakeColor = Color(0xFFEF4444);
  static const Color steerColor = Color(0xFF4F8BFF);
  static const Color rpmNormal = Color(0xFF10B981);
  static const Color rpmWarning = Color(0xFFF59E0B);
  static const Color rpmDanger = Color(0xFFEF4444);

  // Selectable Accent Palettes
  static const Map<String, ThemePalette> palettes = {
    'apex_blue': ThemePalette(
      id: 'apex_blue',
      name: 'Apex Blue',
      accent: Color(0xFF4F8BFF),
      accentDark: Color(0xFF2553B8),
      accentGlow: Color(0xFF7BA8FF),
      borderAccent: Color(0xFF2E4370),
    ),
    'neon_emerald': ThemePalette(
      id: 'neon_emerald',
      name: 'Emerald Pulse',
      accent: Color(0xFF10B981),
      accentDark: Color(0xFF065F46),
      accentGlow: Color(0xFF34D399),
      borderAccent: Color(0xFF124E3B),
    ),
    'f1_red': ThemePalette(
      id: 'f1_red',
      name: 'Crimson Edge',
      accent: Color(0xFFEF4444),
      accentDark: Color(0xFF991B1B),
      accentGlow: Color(0xFFF87171),
      borderAccent: Color(0xFF4C1D1D),
    ),
    'electric_cyan': ThemePalette(
      id: 'electric_cyan',
      name: 'Arctic Cyan',
      accent: Color(0xFF06B6D4),
      accentDark: Color(0xFF155E75),
      accentGlow: Color(0xFF22D3EE),
      borderAccent: Color(0xFF164E63),
    ),
    'racing_gold': ThemePalette(
      id: 'racing_gold',
      name: 'Solar Amber',
      accent: Color(0xFFF59E0B),
      accentDark: Color(0xFF92400E),
      accentGlow: Color(0xFFFBBF24),
      borderAccent: Color(0xFF543A10),
    ),
    'stealth_purple': ThemePalette(
      id: 'stealth_purple',
      name: 'Violet Pulse',
      accent: Color(0xFF8B5CF6),
      accentDark: Color(0xFF5B21B6),
      accentGlow: Color(0xFFA78BFA),
      borderAccent: Color(0xFF3B2168),
    ),
  };

  static ThemePalette getPalette(String? id) =>
      palettes[id] ?? palettes['apex_blue']!;

  static ThemeData themeFor(String themeMode) {
    final palette = getPalette(themeMode);
    return buildTheme(palette);
  }

  static ThemeData get dark => buildTheme(palettes['apex_blue']!);

  static ThemeData buildTheme(ThemePalette palette) {
    final baseText =
        GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: palette.accent,
        secondary: palette.accentGlow,
        surface: surface,
        error: error,
      ),
      scaffoldBackgroundColor: background,
      cardColor: surfaceCard,
      dividerColor: border,
      textTheme: baseText.copyWith(
        headlineMedium: GoogleFonts.spaceGrotesk(
          color: textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          color: textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      iconTheme: const IconThemeData(color: textSecondary),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Colors.white : textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? palette.accent
              : surfaceElevated,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.accent,
        thumbColor: palette.accent,
        inactiveTrackColor: surfaceElevated,
        overlayColor: palette.accent.withValues(alpha: 0.18),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textMuted),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: palette.accent,
        unselectedItemColor: textMuted,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(color: textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class ThemePalette {
  final String id;
  final String name;
  final Color accent;
  final Color accentDark;
  final Color accentGlow;
  final Color borderAccent;

  const ThemePalette({
    required this.id,
    required this.name,
    required this.accent,
    required this.accentDark,
    required this.accentGlow,
    required this.borderAccent,
  });
}

// ── Decorations ────────────────────────────────────────────────────────────────
class AppDecor {
  static BoxDecoration cardDecor = BoxDecoration(
    color: AppTheme.surfaceCard,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppTheme.border),
  );

  static BoxDecoration accentCardDecor = BoxDecoration(
    color: AppTheme.surfaceCard,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppTheme.borderAccent, width: 1.5),
  );

  static BoxDecoration controlButton({
    Color? bg,
    Color? borderColor,
    double radius = 12,
  }) =>
      BoxDecoration(
        color: bg ?? AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? AppTheme.border, width: 1.2),
      );
}
