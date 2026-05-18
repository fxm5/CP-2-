import 'package:flutter/material.dart';
import 'users_management.dart';
import 'story_list_admin.dart';
import 'settings_page.dart';
import 'story_report_page.dart';
import 'theme_service.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  Widget dashboardCard(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => page),
        );
      },
      child: Container(
        height: 130,
        width: 150,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.brandBlue, AppColors.brandBlueDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 42, color: Colors.white),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: const Text("Admin Panel"),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  dashboardCard(
                    context,
                    "Users",
                    Icons.group,
                    const UsersManagementPage(),
                  ),
                  dashboardCard(
                    context,
                    "All Stories",
                    Icons.library_books,
                    const StoryListAdmin(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  dashboardCard(
                    context,
                    "Reports",
                    Icons.analytics,
                    const StoryReportPage(),
                  ),
                  dashboardCard(
                    context,
                    "Settings",
                    Icons.settings,
                    const SettingsPage(isAdmin: true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}