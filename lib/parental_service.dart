import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ParentalService {
  static final ParentalService _instance = ParentalService._internal();
  factory ParentalService() => _instance;
  ParentalService._internal();

  static const String _pinKey = 'parental_pin';
  static const String _enabledKey = 'parental_enabled';
  static const String _allowedAgesKey = 'parental_allowed_ages';
  static const String _allowedThemesKey = 'parental_allowed_themes';
  static const String _screenTimeLimitKey = 'parental_screen_time_minutes';
  static const String _screenTimeUsedKey = 'parental_screen_time_used_today';
  static const String _screenTimeDateKey = 'parental_screen_time_date';
  static const String _lockFavDeleteKey = 'parental_lock_fav_delete';
  static const String _historyKey = 'parental_reading_history';

  // ====== PIN MANAGEMENT ======
  Future<bool> isPinSet() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_pinKey) ?? '').isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pin);
    await prefs.setBool(_enabledKey, true);
  }

  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) == pin;
  }

  Future<void> resetParental() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinKey);
    await prefs.setBool(_enabledKey, false);
    await prefs.remove(_allowedAgesKey);
    await prefs.remove(_allowedThemesKey);
    await prefs.remove(_screenTimeLimitKey);
    await prefs.remove(_lockFavDeleteKey);
  }

  // ====== ENABLED ======
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  // ====== CONTENT FILTERS ======
  Future<List<String>> getAllowedAges() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_allowedAgesKey) ??
        ['3-5 years', '6-8 years', '9-10 years'];
  }

  Future<void> setAllowedAges(List<String> ages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_allowedAgesKey, ages);
  }

  Future<List<String>> getAllowedThemes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_allowedThemesKey) ??
        ['Adventure', 'Education', 'Fairy tales'];
  }

  Future<void> setAllowedThemes(List<String> themes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_allowedThemesKey, themes);
  }

  // ====== SCREEN TIME ======
  Future<int> getScreenTimeLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_screenTimeLimitKey) ?? 0; // 0 = unlimited
  }

  Future<void> setScreenTimeLimit(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_screenTimeLimitKey, minutes);
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<int> getScreenTimeUsedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_screenTimeDateKey) ?? '';
    final today = _todayString();
    if (savedDate != today) {
      // Reset for new day
      await prefs.setString(_screenTimeDateKey, today);
      await prefs.setInt(_screenTimeUsedKey, 0);
      return 0;
    }
    return prefs.getInt(_screenTimeUsedKey) ?? 0;
  }

  Future<void> addScreenTimeMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    final used = await getScreenTimeUsedToday();
    await prefs.setInt(_screenTimeUsedKey, used + minutes);
  }

  Future<bool> isScreenTimeExceeded() async {
    final limit = await getScreenTimeLimit();
    if (limit == 0) return false; // unlimited
    final used = await getScreenTimeUsedToday();
    return used >= limit;
  }

  // ====== LOCK FAVOURITES DELETE ======
  Future<bool> isFavDeleteLocked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_lockFavDeleteKey) ?? false;
  }

  Future<void> setFavDeleteLocked(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lockFavDeleteKey, value);
  }

  // ====== READING HISTORY ======
  Future<List<Map<String, dynamic>>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey) ?? '[]';
    try {
      final List<dynamic> list = jsonDecode(raw);
      return list.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addToHistory({
    required String title,
    required String age,
    required String theme,
    required String length,
  }) async {
    final history = await getHistory();
    history.insert(0, {
      'title': title,
      'age': age,
      'theme': theme,
      'length': length,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
    // Keep last 100 only
    final trimmed = history.take(100).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(trimmed));
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}