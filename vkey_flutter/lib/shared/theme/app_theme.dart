import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Midnight Foundation
  static const Color background = Color(0xFF0C0C1F);
  static const Color surface = Color(0xFF0E0E25);
  static const Color surfaceContainer = Color(0xFF141432);
  static const Color surfaceContainerHigh = Color(0xFF1A1A3D);
  static const Color surfaceContainerHighest = Color(0xFF22224D);

  // Design Accents (Dynamic Defaults)
  static const Color onSurface = Color(0xFFE0E0FF);
  // Higher contrast for onSurfaceVariant to fix readability on light accents
  static const Color onSurfaceVariant = Color(0xFF94A3B8); // Slate 400
  static const Color onSurfaceVariantHigh = Color(
    0xFF64748B,
  ); // Slate 500 for better contrast on lights
  static const Color outlineVariant = Color(0xFF2D2D5F);
  static const Color error = Color(0xFFFF5252);
  static const Color success = Color(0xFF00E676);

  // Preset Palettes
  static const Color neonGreen = Color(0xFF3FFF81);
  static const Color pastelPurple = Color(0xFFC0B3FF); // New Default
  static const Color cyberOrange = Color(0xFFFF8C42);
  static const Color electricBlue = Color(0xFF00D2FF);
  static const Color softRose = Color(0xFFFFB3BA);

  static ThemeData getTheme(Color primary) {
    // Generate derived shades
    final secondary = primary.withValues(alpha: 0.7);
    final tertiary = primary.withValues(alpha: 0.4);

    // Determine contrast for things on primary/accent
    final onPrimary = primary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.dark(
        primary: primary,
        onPrimary: onPrimary,
        secondary: secondary,
        tertiary: tertiary,
        surface: surface,
        surfaceContainer: surfaceContainer,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHighest,
        onSurface: onSurface,
        onSurfaceVariant: onSurfaceVariant,
        outlineVariant: outlineVariant,
        error: error,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.plusJakartaSans(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: onSurface,
          letterSpacing: -1,
        ),
        displayMedium: GoogleFonts.plusJakartaSans(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: onSurface,
        ),
        bodyLarge: GoogleFonts.manrope(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: onSurface,
        ),
        bodyMedium: GoogleFonts.manrope(
          fontSize: 14,
          color: primary.computeLuminance() > 0.5
              ? onSurfaceVariantHigh
              : onSurfaceVariant,
        ),
        labelLarge: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: primary,
        ),
        labelSmall: GoogleFonts.spaceGrotesk(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.5,
          color: onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: surfaceContainerHighest,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: primary.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        hintStyle: GoogleFonts.manrope(
          color: onSurfaceVariant.withValues(alpha: 0.4),
        ),
        prefixIconColor: onSurfaceVariant,
        suffixIconColor: onSurfaceVariant,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
    );
  }

  static ThemeData get darkTheme => getTheme(pastelPurple);
}
