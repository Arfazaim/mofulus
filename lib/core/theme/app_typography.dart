import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  const AppTypography._();

  static TextTheme createTextTheme(BuildContext context, ColorScheme colors) {
    // google_fonts does not have afacadFlux yet, using afacad as fallback
    final displayStyle = GoogleFonts.afacad(
      color: colors.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    // Instrument Sans for Titles, Body, and Labels
    final bodyStyle = GoogleFonts.instrumentSans(
      color: colors.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    
    // Spline Sans Mono for code/metadata if needed, we'll apply it manually 
    // or use it as labelSmall as placeholder.

    return TextTheme(
      displayLarge: displayStyle.copyWith(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 44 / 40,
      ),
      displayMedium: displayStyle.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 36 / 32,
      ),
      displaySmall: displayStyle.copyWith(
        fontSize: 28, // Using headline-lg as fallback
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 34 / 28,
      ),
      headlineMedium: displayStyle.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        height: 34 / 28,
      ),
      headlineSmall: displayStyle.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.15,
        height: 28 / 22,
      ),
      titleLarge: bodyStyle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: bodyStyle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 22 / 16,
      ),
      titleSmall: bodyStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: bodyStyle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: bodyStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
      ),
      bodySmall: bodyStyle.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: bodyStyle.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
        height: 18 / 14,
      ),
      labelMedium: bodyStyle.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelSmall: GoogleFonts.splineSansMono(
        color: colors.onSurface,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
