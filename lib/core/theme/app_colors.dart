import 'package:material_ui/material_ui.dart';

class AppColors {
  const AppColors._();

  // Core Neo-Brutalist Colors
  static const Color ink = Color(0xFF111111);
  static const Color solarYellow = Color(0xFFFFD426);
  static const Color limePop = Color(0xFFC7F252);
  static const Color skyPop = Color(0xFF7CD4FD);
  static const Color lavenderPop = Color(0xFFC4B5FD);
  static const Color coralPop = Color(0xFFFF8A7B);
  static const Color emeraldPop = Color(0xFF6BDBA9);

  // Light Scheme
  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF715C00),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFD426),
    onPrimaryContainer: Color(0xFF1B1C19),
    secondary: Color(0xFF006C4A),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFF85F5C1),
    onSecondaryContainer: Color(0xFF002114),
    tertiary: Color(0xFFAC3228),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFCCC5),
    onTertiaryContainer: Color(0xFF410001),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFFBF9F4),
    onSurface: Color(0xFF1B1C19),
    surfaceContainerHighest: Color(0xFFE4E2DD),
    onSurfaceVariant: Color(0xFF4D4632),
    outline: Color(0xFF1B1C19), // Neo-brutalist strong outline
    outlineVariant: Color(0xFFD0C6AC),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  // Dark Scheme
  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFF3D8),
    onPrimary: Color(0xFF3B2F00),
    primaryContainer: Color(0xFFFFD426),
    onPrimaryContainer: Color(0xFF1B1C19),
    secondary: Color(0xFF6BDBA9),
    onSecondary: Color(0xFF003825),
    secondaryContainer: Color(0xFF2BA376),
    onSecondaryContainer: Color(0xFF00190E),
    tertiary: Color(0xFFFFF1EF),
    onTertiary: Color(0xFF690003),
    tertiaryContainer: Color(0xFFFFCCC5),
    onTertiaryContainer: Color(0xFF410001),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF131411),
    onSurface: Color(0xFFE4E2DD),
    surfaceContainerHighest: Color(0xFF343532),
    onSurfaceVariant: Color(0xFFD0C6AC),
    outline: Color(0xFF999078),
    outlineVariant: Color(0xFF4D4632),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );
}
