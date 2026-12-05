import 'package:flutter/material.dart';

class AppTheme {
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.dark);

  static bool get isDark => themeModeNotifier.value == ThemeMode.dark;

  static void toggleTheme() {
    themeModeNotifier.value =
        isDark ? ThemeMode.light : ThemeMode.dark;
  }

  static void setDark(bool dark) {
    themeModeNotifier.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  static const Color primaryNavy = Color(0xFF0F1115);
  static const Color secondaryNavy = Color(0xFF181B20);
  static const Color surfaceNavy = Color(0xFF1E222A);
  static const Color cardNavy = Color(0xFF181B20);
  static const Color darkBorder = Color(0xFF2A2E37);

  static const Color lightBackground = Color(0xFFF8F7F4);
  static const Color lightBorder = Color(0xFFE5E2DC);
  static const Color lightInkPrimary = Color(0xFF1C1917);
  static const Color lightInkSecondary = Color(0xFF57534E);

  static const Color bordeauxDark = Color(0xFF7F1D1D);
  static const Color bordeaux = Color(0xFF991B1B);
  static const Color bordeauxLight = Color(0xFFB91C1C);
  static const Color bordeauxNav = Color(0xFF881337);

  static const Color accentCyan = Color(0xFFD97706);
  static const Color accentBlue = Color(0xFF991B1B);
  static const Color electricBlue = Color(0xFF7F1D1D);

  static const Color courtroomRed = Color(0xFF991B1B);
  static const Color courtroomRose = Color(0xFFB91C1C);
  static const Color courtroomAmber = Color(0xFFD97706);
  static const Color courtroomGold = Color(0xFFF59E0B);
  static const Color courtroomGoldBright = Color(0xFFFBBF24);
  static const Color courtroomEmerald = Color(0xFFD97706);
  static const Color courtroomIndigo = Color(0xFF7F1D1D);

  static const Color textLight = Color(0xFFF8F7F4);
  static const Color textMuted = Color(0xFFA8A29E);
  static const Color textDim = Color(0xFF78716C);

  static const Color glassWhite = Color(0x1AFFFFFF);
  static const Color glassBorder = Color(0x2BFFFFFF);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: primaryNavy,
      colorScheme: const ColorScheme.dark(
        primary: bordeaux,
        secondary: courtroomGold,
        surface: secondaryNavy,
        onPrimary: Colors.white,
        onSurface: textLight,
      ),
      fontFamily: null,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textLight,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        iconTheme: IconThemeData(color: textLight),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: bordeauxDark,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondaryNavy,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: courtroomGold, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textDim, fontSize: 14),
        labelStyle: const TextStyle(color: textMuted, fontSize: 14),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: bordeauxDark,
        secondary: courtroomAmber,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSurface: lightInkPrimary,
      ),
      fontFamily: null,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: lightInkPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        iconTheme: IconThemeData(color: lightInkPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: bordeauxDark,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
