import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'auth_gate.dart';
import 'app_localizations.dart';
import 'theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  print("Initializing Firebase...");
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print("Firebase initialized successfully");
    } else {
      print("Firebase already initialized — skipping");
    }
  } catch (e) {
    if (e.toString().contains('duplicate-app')) {
      print("Firebase already exists — continuing");
    } else {
      print("Firebase initialization failed: $e");
    }
  }

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  static _MyAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>();

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppLanguage appLanguage = AppLanguage();
  final AppTheme appTheme = AppTheme();

  @override
  void initState() {
    super.initState();
    appLanguage.loadLanguage();
    appTheme.load();
  }

  void changeLanguage(String code) {
    appLanguage.setLanguage(code);
  }

  void changeThemeMode(AppThemeMode mode) {
    appTheme.setMode(mode);
  }

  // Backwards compat — old code that calls changeTheme(bool) will still work
  void changeTheme(bool isDark) {
    appTheme.setMode(isDark ? AppThemeMode.dark : AppThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([appLanguage, appTheme]),
      builder: (context, _) {
        return AppLanguageProvider(
          language: appLanguage,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildLightTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: appTheme.materialMode,
            locale: appLanguage.locale,
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const AuthGate(),
          ),
        );
      },
    );
  }
}

// ====== EXPOSE THEME GETTER FOR SETTINGS PAGE ======
AppTheme? appThemeOf(BuildContext context) {
  final state = MyApp.of(context);
  return state?.appTheme;
}