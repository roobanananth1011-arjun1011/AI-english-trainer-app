import 'package:flutter/material.dart';

/// Design tokens matching the Kavya AI Partner UI specification mockups.
class AppColors {
  const AppColors._();

  // Surfaces & neutrals
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF1F3FA);
  static const Color border = Color(0xFFE7EAF3);
  static const Color divider = Color(0xFFEEF1F7);

  // Typography
  static const Color textPrimary = Color(0xFF14162E);
  static const Color textSecondary = Color(0xFF666D87);
  static const Color textMuted = Color(0xFF9198B0);

  // Brand purples & indigos (Hero card, CTA, active states)
  static const Color heroDark = Color(0xFF23187A);
  static const Color heroMid = Color(0xFF3E29B5);
  static const Color heroBright = Color(0xFF623CEA);
  static const Color primary = Color(0xFF4F37C8);
  static const Color primaryBright = Color(0xFF6A4DFF);
  static const Color primarySoft = Color(0xFFEEEBFF);
  static const Color accentBlue = Color(0xFF2D5BFF);
  static const Color accentBlueSoft = Color(0xFFEBF0FF);

  // Bilingual pill gradient
  static const Color tamilPink = Color(0xFF9333EA);
  static const Color tamilIndigo = Color(0xFF4F46E5);

  // Semantic colors
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldBright = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldBorder = Color(0xFFA7F3D0);

  static const Color teal = Color(0xFF14B8A6);
  static const Color tealSoft = Color(0xFFE6FAF7);

  static const Color amber = Color(0xFFF59E0B);
  static const Color amberDark = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFF4DF);

  static const Color coral = Color(0xFFEF4444);
  static const Color coralDark = Color(0xFFDC2626);
  static const Color coralSoft = Color(0xFFFEF2F2);
  static const Color coralBorder = Color(0xFFFECACA);

  // User bubble tint
  static const Color userBubble = Color(0xFFF0F3FF);
  static const Color userBubbleBorder = Color(0xFFDDE4FF);

  // Chart bars
  static const Color chartBlue = Color(0xFF3358F4);
  static const Color chartTeal = Color(0xFF18A999);
  static const Color chartEmpty = Color(0xFFE2E6F0);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      Color(0xFF24177A),
      Color(0xFF3F27B4),
      Color(0xFF5D34DC),
    ],
    stops: <double>[0.0, 0.55, 1.0],
  );

  static const LinearGradient micButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      Color(0xFF6A4DFF),
      Color(0xFF472DC7),
    ],
  );

  static const LinearGradient bilingualToggleGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[
      Color(0xFF6D28D9),
      Color(0xFFA21CAF),
    ],
  );
}

class AppTheme {
  const AppTheme._();

  static const List<String> _fontFallback = <String>[
    'SF Pro Display',
    'SF Pro Text',
    'Roboto',
    'Tamil Sangam MN',
    'Noto Sans Tamil',
    'sans-serif',
  ];

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.emerald,
        surface: AppColors.surface,
        error: AppColors.coral,
      ),
    );

    final textTheme = base.textTheme
        .apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        )
        .copyWith(
          headlineSmall: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.textPrimary,
            fontFamilyFallback: _fontFallback,
          ),
          titleLarge: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.textPrimary,
            fontFamilyFallback: _fontFallback,
          ),
          titleMedium: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.textPrimary,
            fontFamilyFallback: _fontFallback,
          ),
          titleSmall: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontFamilyFallback: _fontFallback,
          ),
          bodyLarge: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: AppColors.textPrimary,
            fontFamilyFallback: _fontFallback,
          ),
          bodyMedium: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            height: 1.4,
            color: AppColors.textSecondary,
            fontFamilyFallback: _fontFallback,
          ),
          bodySmall: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            height: 1.35,
            color: AppColors.textMuted,
            fontFamilyFallback: _fontFallback,
          ),
          labelLarge: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            fontFamilyFallback: _fontFallback,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
