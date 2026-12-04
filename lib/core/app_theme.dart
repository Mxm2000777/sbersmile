import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Brand — Sber dark dopamine palette
  static const background = Color(0xFF0A0E1A);
  static const surface = Color(0xFF131929);
  static const surfaceRaised = Color(0xFF1C2537);
  static const border = Color(0xFF2A3650);

  static const accentGreen = Color(0xFF21A038);
  static const accentGreenBright = Color(0xFF2DCC4F);
  static const accentGreenMuted = Color(0xFF1A7E2C);

  static const textPrimary = Color(0xFFF0F4FF);
  static const textSecondary = Color(0xFF8A97B8);
  static const textMuted = Color(0xFF4F5E80);

  // Semantic
  static const success = Color(0xFF21A038);
  static const warning = Color(0xFFFFB300);
  static const danger = Color(0xFFE53935);
  static const info = Color(0xFF1E88E5);
}

abstract final class AppTheme {
  static const fontFamily = 'SF Pro Display';

  static ThemeData get light => ThemeData(
    fontFamily: fontFamily,
    brightness: Brightness.light,
    scaffoldBackgroundColor: HomeColors.background,
    colorScheme: ColorScheme.fromSeed(seedColor: HomeColors.sberGreen),
    appBarTheme: const AppBarTheme(
      backgroundColor: HomeColors.background,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    ),
  );

  static ThemeData get dark => ThemeData(
    fontFamily: fontFamily,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accentGreen,
      onPrimary: AppColors.textPrimary,
      secondary: AppColors.accentGreenBright,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 48,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
      ),
      displayMedium: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 36,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        color: AppColors.textSecondary,
        fontSize: 14,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentGreen,
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
  );
}

/// Локальная палитра светлой темы главной страницы (как на макете SberSmile)
abstract final class HomeColors {
  static const designBackground = Color(0xFFFFFFFF);
  static const homeCardGradient = LinearGradient(
    colors: [Color(0xFF98CC49), Color(0xFF259F34)],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );
  static const homeTileGradient = LinearGradient(
    colors: [Color(0xFFF4FAF6), Color(0xFFF0FAFB)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const background = Color(0xFFF5F6F8);
  static const cardWhite = Color(0xFFFFFFFF);
  static const cardMuted = Color(0xFFEBECEF);

  static const heroMintTop = Color(0xFFECF9F1);
  static const heroMintBottom = Color(0xFFDDF4EC);

  static const sberGreen = Color(0xFF21A038);
  static const sberGreenDark = Color(0xFF0C8C52);
  static const sberGreenBright = Color(0xFF2CB549);

  static const challengeStart = Color(0xFF1CAE4B);
  static const challengeEnd = Color(0xFF0B8A63);

  static const textPrimary = Color(0xFF14181F);
  static const textSecondary = Color(0xFF6F7889);
  static const textMuted = Color(0xFF9AA3B2);

  static const purpleAccent = Color(0xFF7563EB);
  static const purpleSoft = Color(0xFFE4E0FA);
  static const greenSoft = Color(0xFFE5F6EB);
  static const blueIcon = Color(0xFF2F80ED);
  static const notificationRed = Color(0xFFE53935);
}
