import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode { light, dark, system }

class AppTheme extends ChangeNotifier {
  AppThemeMode _mode = AppThemeMode.system;
  AppThemeMode get mode => _mode;

  ThemeMode get materialMode {
    switch (_mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('app_theme_mode') ?? 'system';
    switch (stored) {
      case 'light':
        _mode = AppThemeMode.light;
        break;
      case 'dark':
        _mode = AppThemeMode.dark;
        break;
      default:
        _mode = AppThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> setMode(AppThemeMode newMode) async {
    _mode = newMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_theme_mode', newMode.name);
    notifyListeners();
  }
}

// ====== BRAND COLORS ======
class AppColors {
  static const Color brandBlue = Color(0xff3A9CCB);
  static const Color brandBlueDark = Color(0xff1F6B91);
  static const Color brandLight = Color(0xff7EC8E3);
  static const Color brandPurple = Color(0xffd9a3f7);
  static const Color brandPink = Color(0xfff2d5ff);

  // Light surfaces
  static const Color lightBg = Color(0xfff5f5f5);
  static const Color lightCard = Colors.white;

  // Dark surfaces
  static const Color darkBg = Color(0xff0f1419);
  static const Color darkCard = Color(0xff1a2230);
  static const Color darkCardHigher = Color(0xff242d3d);
}

// ====== EXTENSION: theme-aware accent colors ======
extension AppColorScheme on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get cardBg => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get scaffoldBg => isDark ? AppColors.darkBg : AppColors.lightBg;
  Color get tileColor => isDark
      ? AppColors.darkCardHigher
      : AppColors.brandLight.withOpacity(0.5);
  Color get textPrimary => isDark ? Colors.white : Colors.black87;
  Color get textSecondary => isDark ? Colors.white70 : Colors.black54;
  Color get dividerC => isDark ? Colors.white12 : Colors.black12;
  Color get hintBg => isDark ? const Color(0xff2a3548) : Colors.white;
}

// ====== LIGHT THEME ======
ThemeData buildLightTheme() {
  const seed = AppColors.brandBlue;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.lightBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: seed,
      surface: AppColors.lightCard,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.brandBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.brandBlue,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardTheme(
      color: AppColors.lightCard,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.brandBlue,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    ),
    iconTheme: const IconThemeData(color: Colors.black87),
    dividerColor: Colors.black12,
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.brandBlue,
      unselectedItemColor: Colors.black54,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.brandBlue,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.brandBlue;
        return Colors.grey;
      }),
    ),
  );
}

// ====== DARK THEME ======
ThemeData buildDarkTheme() {
  const seed = AppColors.brandBlue;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      primary: AppColors.brandBlue,
      surface: AppColors.darkCard,
      onSurface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkCard,
      foregroundColor: Colors.white,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.darkCard,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardTheme(
      color: AppColors.darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Colors.white12),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.brandBlue,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkCardHigher,
      hintStyle: const TextStyle(color: Colors.white54),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    ),
    iconTheme: const IconThemeData(color: Colors.white70),
    dividerColor: Colors.white12,
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.darkCard,
      selectedItemColor: AppColors.brandLight,
      unselectedItemColor: Colors.white54,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.brandLight,
    ),
    dialogTheme: DialogTheme(
      backgroundColor: AppColors.darkCard,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: Colors.white70,
      textColor: Colors.white,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.brandLight;
        return Colors.grey.shade400;
      }),
    ),
  );
}