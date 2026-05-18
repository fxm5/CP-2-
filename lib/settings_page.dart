import 'package:flutter/material.dart';
import 'main.dart';
import 'account_page.dart';
import 'chat_page.dart';
import 'admin_account_page.dart';
import 'app_localizations.dart';
import 'notifications_settings_page.dart';
import 'offline_storage_page.dart';
import 'parental_service.dart';
import 'parental_controls_page.dart';
import 'pin_input_page.dart';
import 'theme_service.dart';

class SettingsPage extends StatefulWidget {
  final bool isAdmin;

  const SettingsPage({super.key, this.isAdmin = false});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Widget _tileWrap({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        boxShadow: context.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
        border: context.isDark
            ? Border.all(color: Colors.white12)
            : null,
      ),
      child: child,
    );
  }

  Widget accountTile() {
    return _tileWrap(
      child: ListTile(
        leading: Icon(
          widget.isAdmin ? Icons.admin_panel_settings : Icons.person,
          color: AppColors.brandBlue,
        ),
        title: Text(widget.isAdmin ? "Admin Account" : tr(context, 'account')),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => widget.isAdmin
                  ? const AdminAccountPage()
                  : const AccountPage(),
            ),
          );
        },
      ),
    );
  }

  Widget notificationTile() {
    return _tileWrap(
      child: ListTile(
        leading: const Icon(Icons.notifications, color: Colors.orange),
        title: Text(widget.isAdmin
            ? "Admin Notifications"
            : tr(context, 'notification')),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const NotificationsSettingsPage(),
            ),
          );
        },
      ),
    );
  }

  Widget offlineStorageTile() {
    return _tileWrap(
      child: ListTile(
        leading: const Icon(Icons.cloud_download, color: Colors.green),
        title: Text(tr(context, 'offline_storage')),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const OfflineStoragePage(),
            ),
          );
        },
      ),
    );
  }

  Widget chatbotTile() {
    return _tileWrap(
      child: ListTile(
        leading: const Icon(Icons.smart_toy, color: Colors.purple),
        title: Text(widget.isAdmin ? "Support Chat" : tr(context, 'chatbot')),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ChatPage(),
            ),
          );
        },
      ),
    );
  }

  Widget languageTile() {
    final appLang = AppLanguageProvider.of(context);
    final isArabic = appLang?.isArabic ?? false;

    return _tileWrap(
      child: ListTile(
        leading: const Icon(Icons.language, color: Colors.teal),
        title: Text(tr(context, 'language')),
        subtitle: Text(isArabic ? 'العربية' : 'English'),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.arrow_drop_down),
          onSelected: (value) {
            MyApp.of(context)?.changeLanguage(value);
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'en',
              child: Row(
                children: [
                  if (!isArabic)
                    const Icon(Icons.check, color: Colors.green, size: 18),
                  if (!isArabic) const SizedBox(width: 8),
                  const Text('🇬🇧  English'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'ar',
              child: Row(
                children: [
                  if (isArabic)
                    const Icon(Icons.check, color: Colors.green, size: 18),
                  if (isArabic) const SizedBox(width: 8),
                  const Text('🇸🇦  العربية'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====== APPEARANCE: 3-segment LIGHT / DARK / SYSTEM ======
  Widget appearanceTile() {
    final appTheme = appThemeOf(context);
    final currentMode = appTheme?.mode ?? AppThemeMode.system;

    Widget segment(AppThemeMode mode, IconData icon, String label) {
      final selected = currentMode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => MyApp.of(context)?.changeThemeMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.brandBlue : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected ? Colors.white : context.textSecondary,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    color: selected ? Colors.white : context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _tileWrap(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.palette, color: Colors.indigo),
                const SizedBox(width: 12),
                Text(
                  tr(context, 'appearance'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.isDark
                    ? Colors.white10
                    : Colors.black.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  segment(AppThemeMode.light, Icons.light_mode,
                      tr(context, 'theme_light')),
                  const SizedBox(width: 4),
                  segment(AppThemeMode.dark, Icons.dark_mode,
                      tr(context, 'theme_dark')),
                  const SizedBox(width: 4),
                  segment(AppThemeMode.system, Icons.settings_brightness,
                      tr(context, 'theme_system')),
                ],
              ),
            ),
            if (currentMode == AppThemeMode.system) ...[
              const SizedBox(height: 8),
              Text(
                tr(context, 'theme_system_sub'),
                style: TextStyle(
                  fontSize: 11,
                  color: context.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> openParentalControls() async {
    final pinSet = await ParentalService().isPinSet();

    if (!mounted) return;

    if (!pinSet) {
      final created = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PinInputPage(mode: PinMode.setup),
        ),
      );
      if (created == true && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ParentalControlsPage(),
          ),
        );
      }
    } else {
      final unlocked = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PinInputPage(mode: PinMode.unlock),
        ),
      );
      if (unlocked == true && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ParentalControlsPage(),
          ),
        );
      }
    }
  }

  Widget parentalTile() {
    return _tileWrap(
      child: ListTile(
        leading: const Icon(Icons.shield, color: Colors.red),
        title: Text(tr(context, 'parental_controls')),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: openParentalControls,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isAdmin
            ? "Admin Settings"
            : tr(context, 'settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          accountTile(),
          appearanceTile(),
          languageTile(),
          notificationTile(),
          offlineStorageTile(),
          parentalTile(),
          chatbotTile(),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}