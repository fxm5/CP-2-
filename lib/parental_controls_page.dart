import 'package:flutter/material.dart';
import 'app_localizations.dart';
import 'parental_service.dart';
import 'pin_input_page.dart';
import 'parental_history_page.dart';

class ParentalControlsPage extends StatefulWidget {
  const ParentalControlsPage({super.key});

  @override
  State<ParentalControlsPage> createState() => _ParentalControlsPageState();
}

class _ParentalControlsPageState extends State<ParentalControlsPage> {
  bool isLoading = true;
  List<String> allowedAges = [];
  List<String> allowedThemes = [];
  int screenTimeLimit = 0;
  int screenTimeUsed = 0;
  bool lockFavDelete = false;

  final allAges = const ['3-5 years', '6-8 years', '9-10 years'];
  final allThemes = const ['Adventure', 'Education', 'Fairy tales'];
  final screenTimeOptions = const [0, 15, 30, 45, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  Future<void> loadAll() async {
    final p = ParentalService();
    final ages = await p.getAllowedAges();
    final themes = await p.getAllowedThemes();
    final limit = await p.getScreenTimeLimit();
    final used = await p.getScreenTimeUsedToday();
    final lock = await p.isFavDeleteLocked();

    if (!mounted) return;
    setState(() {
      allowedAges = ages;
      allowedThemes = themes;
      screenTimeLimit = limit;
      screenTimeUsed = used;
      lockFavDelete = lock;
      isLoading = false;
    });
  }

  Future<void> toggleAge(String age) async {
    final newList = List<String>.from(allowedAges);
    if (newList.contains(age)) {
      if (newList.length == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'select_at_least_one'))),
        );
        return;
      }
      newList.remove(age);
    } else {
      newList.add(age);
    }
    await ParentalService().setAllowedAges(newList);
    setState(() => allowedAges = newList);
  }

  Future<void> toggleTheme(String theme) async {
    final newList = List<String>.from(allowedThemes);
    if (newList.contains(theme)) {
      if (newList.length == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'select_at_least_one'))),
        );
        return;
      }
      newList.remove(theme);
    } else {
      newList.add(theme);
    }
    await ParentalService().setAllowedThemes(newList);
    setState(() => allowedThemes = newList);
  }

  Future<void> setScreenTime(int minutes) async {
    await ParentalService().setScreenTimeLimit(minutes);
    setState(() => screenTimeLimit = minutes);
  }

  Future<void> toggleFavLock(bool value) async {
    await ParentalService().setFavDeleteLocked(value);
    setState(() => lockFavDelete = value);
  }

  Future<void> changePin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PinInputPage(mode: PinMode.change),
      ),
    );
  }

  Future<void> resetAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(context, 'reset_parental')),
        content: Text(tr(context, 'reset_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(context, 'cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr(context, 'clear'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ParentalService().resetParental();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'reset_done'))),
      );
      Navigator.pop(context);
    }
  }

  Widget sectionTitle(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue.shade700),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: child,
    );
  }

  Widget chip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.blue : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.check_circle : Icons.cancel,
              color: selected ? Colors.white : Colors.grey.shade500,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMinutes(int m) {
    if (m == 0) return tr(context, 'unlimited');
    return '$m ${tr(context, 'minutes')}';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final remaining =
        screenTimeLimit == 0 ? 0 : (screenTimeLimit - screenTimeUsed).clamp(0, screenTimeLimit);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(tr(context, 'parental_controls')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ====== ALLOWED AGES ======
          sectionTitle(tr(context, 'allowed_ages'), Icons.child_care),
          card(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allAges.map((age) {
                return chip(
                  age,
                  allowedAges.contains(age),
                  () => toggleAge(age),
                );
              }).toList(),
            ),
          ),

          // ====== ALLOWED THEMES ======
          sectionTitle(tr(context, 'allowed_themes'), Icons.palette),
          card(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allThemes.map((theme) {
                return chip(
                  theme,
                  allowedThemes.contains(theme),
                  () => toggleTheme(theme),
                );
              }).toList(),
            ),
          ),

          // ====== SCREEN TIME ======
          sectionTitle(tr(context, 'screen_time'), Icons.timer),
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'screen_time_sub'),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: screenTimeOptions.map((m) {
                    return chip(
                      _formatMinutes(m),
                      screenTimeLimit == m,
                      () => setScreenTime(m),
                    );
                  }).toList(),
                ),
                if (screenTimeLimit > 0) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (screenTimeUsed / screenTimeLimit).clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        screenTimeUsed >= screenTimeLimit
                            ? Colors.red
                            : Colors.green,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${tr(context, 'time_used_today')}: $screenTimeUsed min',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        '${tr(context, 'time_remaining')}: $remaining min',
                        style: TextStyle(
                          fontSize: 12,
                          color: remaining > 0 ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ====== LOCK FAVOURITES DELETE ======
          sectionTitle('', Icons.shield),
          card(
            child: SwitchListTile(
              value: lockFavDelete,
              onChanged: toggleFavLock,
              activeColor: Colors.blue,
              contentPadding: EdgeInsets.zero,
              title: Text(
                tr(context, 'lock_fav_delete'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                tr(context, 'lock_fav_delete_sub'),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ),
          ),

          // ====== READING HISTORY ======
          sectionTitle('', Icons.history),
          card(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history, color: Colors.blue),
              title: Text(tr(context, 'reading_history')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ParentalHistoryPage(),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 20),

          // ====== CHANGE PIN ======
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
            ),
            child: ListTile(
              leading: const Icon(Icons.password, color: Colors.blue),
              title: Text(tr(context, 'change_pin')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: changePin,
            ),
          ),
          const SizedBox(height: 10),

          // ====== RESET ALL ======
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
            ),
            child: ListTile(
              leading: const Icon(Icons.restart_alt, color: Colors.red),
              title: Text(
                tr(context, 'reset_parental'),
                style: const TextStyle(color: Colors.red),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: resetAll,
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}