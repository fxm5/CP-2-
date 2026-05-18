import 'dart:async';
import 'package:flutter/material.dart';
import 'favourite_story_page.dart';
import 'generated_stories.dart';
import 'chat_page.dart';
import 'settings_page.dart';
import 'account_page.dart';
import 'app_localizations.dart';
import 'parental_service.dart';
import 'pin_input_page.dart';
import 'theme_service.dart';

class SelectionProfilePage extends StatefulWidget {
  const SelectionProfilePage({super.key});

  @override
  State<SelectionProfilePage> createState() => _SelectionProfilePageState();
}

class _SelectionProfilePageState extends State<SelectionProfilePage>
    with WidgetsBindingObserver {
  // ====== INTERNAL CANONICAL VALUES (always English) ======
  String ageGroup = '';      // e.g. '3-5 years'
  String storyLength = '';   // e.g. 'Short'
  String theme = '';         // e.g. 'Adventure'

  List<String> allowedAges = const ['3-5 years', '6-8 years', '9-10 years'];
  List<String> allowedThemes = const ['Adventure', 'Education', 'Fairy tales'];
  bool timeExceeded = false;

  Timer? _screenTimer;

  // ====== CANONICAL OPTIONS (don't translate these) ======
  static const ageOptions = ['3-5 years', '6-8 years', '9-10 years'];
  static const lengthOptions = ['Short', 'Medium', 'Long'];
  static const themeOptions = ['Adventure', 'Education', 'Fairy tales'];

  // ====== TRANSLATION HELPERS (for display only) ======
  String _ageLabel(String canonical) {
    switch (canonical) {
      case '3-5 years':
        return tr(context, 'years_3_5');
      case '6-8 years':
        return tr(context, 'years_6_8');
      case '9-10 years':
        return tr(context, 'years_9_10');
    }
    return canonical;
  }

  String _lengthLabel(String canonical) {
    switch (canonical) {
      case 'Short':
        return tr(context, 'short');
      case 'Medium':
        return tr(context, 'medium');
      case 'Long':
        return tr(context, 'long');
    }
    return canonical;
  }

  String _themeLabel(String canonical) {
    switch (canonical) {
      case 'Adventure':
        return tr(context, 'adventure');
      case 'Education':
        return tr(context, 'education');
      case 'Fairy tales':
        return tr(context, 'fairy_tales');
    }
    return canonical;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadParentalSettings();
    startScreenTimeTracker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _screenTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      loadParentalSettings();
    }
  }

  Future<void> loadParentalSettings() async {
    final ages = await ParentalService().getAllowedAges();
    final themes = await ParentalService().getAllowedThemes();
    final exceeded = await ParentalService().isScreenTimeExceeded();

    if (!mounted) return;
    setState(() {
      allowedAges = ages;
      allowedThemes = themes;
      timeExceeded = exceeded;

      // Clear out any selection that was just blocked by parent
      if (ageGroup.isNotEmpty && !ages.contains(ageGroup)) {
        ageGroup = '';
      }
      if (theme.isNotEmpty && !themes.contains(theme)) {
        theme = '';
      }
    });
  }

  void startScreenTimeTracker() {
    _screenTimer = Timer.periodic(const Duration(minutes: 1), (_) async {
      await ParentalService().addScreenTimeMinutes(1);
      final exceeded = await ParentalService().isScreenTimeExceeded();
      if (mounted && exceeded != timeExceeded) {
        setState(() => timeExceeded = exceeded);
      }
    });
  }

  Future<void> requestUnlock() async {
    final pinSet = await ParentalService().isPinSet();
    if (!pinSet) {
      setState(() => timeExceeded = false);
      return;
    }
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const PinInputPage(mode: PinMode.unlock),
      ),
    );
    if (ok == true && mounted) {
      final prefs = await ParentalService().getScreenTimeUsedToday();
      await ParentalService().addScreenTimeMinutes(-prefs);
      setState(() => timeExceeded = false);
    }
  }

  // ====== BUILD ONE RADIO using canonical values ======
  Widget buildRadio({
    required String canonicalValue,
    required String label,
    required String groupValue,
    required Function(String) onChanged,
    bool enabled = true,
  }) {
    return RadioListTile<String>(
      value: canonicalValue,
      groupValue: groupValue,
      onChanged: enabled ? (value) => onChanged(value!) : null,
      activeColor: Colors.teal,
      title: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: enabled ? Theme.of(context).textTheme.bodyLarge?.color : Colors.grey,
                decoration: enabled ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
          if (!enabled)
            const Icon(Icons.lock, size: 16, color: Colors.grey),
        ],
      ),
    );
  }

  void generateStory() async {
    // Validate selections (now comparing canonical values)
    if (ageGroup.isEmpty || storyLength.isEmpty || theme.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'please_select_all'))),
      );
      return;
    }

    // Re-check filters (using canonical values)
    final latestAllowedAges = await ParentalService().getAllowedAges();
    final latestAllowedThemes = await ParentalService().getAllowedThemes();

    if (!latestAllowedAges.contains(ageGroup)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.lock, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(tr(context, 'age_blocked'))),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => ageGroup = '');
      await loadParentalSettings();
      return;
    }

    if (!latestAllowedThemes.contains(theme)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.lock, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(tr(context, 'theme_blocked'))),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => theme = '');
      await loadParentalSettings();
      return;
    }

    final exceeded = await ParentalService().isScreenTimeExceeded();
    if (exceeded) {
      if (!mounted) return;
      setState(() => timeExceeded = true);
      return;
    }

    final appLang = AppLanguageProvider.of(context);
    final lang = appLang?.locale.languageCode ?? 'en';

    await ParentalService().addToHistory(
      title: '$theme story',
      age: ageGroup,
      theme: theme,
      length: storyLength,
    );

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GeneratedStoriesPage(
          age: ageGroup,
          length: storyLength,
          theme: theme,
          languageCode: lang,
        ),
      ),
    );
  }

  void handleBottomNav(int index) async {
    if (index == 0) return;

    if (index == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatPage()),
      );
    } else if (index == 2) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FavouriteStoryPage()),
      );
    } else if (index == 3) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => SettingsPage()),
      );
    } else if (index == 4) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AccountPage()),
      );
    }

    if (mounted) {
      await loadParentalSettings();
    }
  }

  Widget buildTimeExceededScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.timer_off, size: 60, color: Colors.red),
            ),
            const SizedBox(height: 24),
            Text(
              tr(context, 'time_exceeded_title'),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              tr(context, 'time_exceeded_body'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: requestUnlock,
                icon: const Icon(Icons.lock_open),
                label: Text(tr(context, 'unlock_to_continue')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (timeExceeded) {
      return Scaffold(
        backgroundColor: context.scaffoldBg,
        appBar: AppBar(
          backgroundColor: Colors.blue,
          title: Text(tr(context, 'selection_profile')),
        ),
        body: buildTimeExceededScreen(),
      );
    }

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(tr(context, 'selection_profile')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // ====== AGE GROUP ======
            Text(
              tr(context, 'select_age_group'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            ...ageOptions.map((age) {
              return buildRadio(
                canonicalValue: age,
                label: _ageLabel(age),
                groupValue: ageGroup,
                onChanged: (val) => setState(() => ageGroup = val),
                enabled: allowedAges.contains(age),
              );
            }),

            const SizedBox(height: 16),

            // ====== STORY LENGTH ======
            Text(
              tr(context, 'choose_story_length'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            ...lengthOptions.map((len) {
              return buildRadio(
                canonicalValue: len,
                label: _lengthLabel(len),
                groupValue: storyLength,
                onChanged: (val) => setState(() => storyLength = val),
              );
            }),

            const SizedBox(height: 16),

            // ====== THEME ======
            Text(
              tr(context, 'choose_themes'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            ...themeOptions.map((t) {
              return buildRadio(
                canonicalValue: t,
                label: _themeLabel(t),
                groupValue: theme,
                onChanged: (val) => setState(() => theme = val),
                enabled: allowedThemes.contains(t),
              );
            }),

            const SizedBox(height: 24),
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 50, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: generateStory,
                child: Text(tr(context, 'generate_story')),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.black,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        onTap: handleBottomNav,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: ""),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: ""),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: ""),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: ""),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: ""),
        ],
      ),
    );
  }
}