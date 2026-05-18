import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'theme_service.dart';

class StoryReportPage extends StatefulWidget {
  const StoryReportPage({super.key});

  @override
  State<StoryReportPage> createState() => _StoryReportPageState();
}

class _StoryReportPageState extends State<StoryReportPage> {
  bool isLoading = true;
  Map<String, dynamic> stats = {};
  int touchedPieIndex = -1;

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  // ====== NORMALIZE LABELS ======
  String normalizeAgeLabel(String value) {
    final v = value.trim();
    switch (v) {
      case '3-5':
      case '3-5 years':
      case '3-5 سنوات':
        return '3-5 years';
      case '6-8':
      case '6-8 years':
      case '6-8 سنوات':
        return '6-8 years';
      case '9-10':
      case '9-10 years':
      case '9-10 سنوات':
        return '9-10 years';
      default:
        return v.isEmpty ? 'Unknown' : v;
    }
  }

  String normalizeThemeLabel(String value) {
    final v = value.trim().toLowerCase();
    if (v == 'fairy tales' || v == 'fairy tale' || v == 'حكايات خيالية') {
      return 'Fairy tales';
    }
    if (v == 'education' || v == 'educational' || v == 'تعليمية') {
      return 'Education';
    }
    if (v == 'adventure' || v == 'مغامرة') return 'Adventure';
    return value.trim().isEmpty ? 'Unknown' : value.trim();
  }

  String normalizeLengthLabel(String value) {
    final v = value.trim().toLowerCase();
    if (v == 'short' || v == 'قصيرة') return 'Short';
    if (v == 'medium' || v == 'متوسطة') return 'Medium';
    if (v == 'long' || v == 'طويلة') return 'Long';
    return value.trim().isEmpty ? 'Unknown' : value.trim();
  }

  // ====== SMART DETECTION (FALLBACK FOR OLD STORIES) ======

  // Detect theme by analyzing title + subtitle + page text
  String detectTheme(Map<String, dynamic> fav) {
    final explicit = (fav['theme'] ?? '').toString().trim();
    if (explicit.isNotEmpty) return normalizeThemeLabel(explicit);

    // Combine all text for analysis
    final title = (fav['title'] ?? '').toString().toLowerCase();
    final subtitle = (fav['subtitle'] ?? '').toString().toLowerCase();

    String pagesText = '';
    final pages = fav['pages'];
    if (pages is List) {
      for (final p in pages.take(2)) {
        if (p is Map) {
          pagesText += ' ${(p['text'] ?? '').toString().toLowerCase()}';
        }
      }
    }

    final allText = '$title $subtitle $pagesText';

    // Fairy tales keywords
    const fairyKeywords = [
      'fairy', 'magic', 'wizard', 'princess', 'prince', 'dragon', 'witch',
      'unicorn', 'castle', 'kingdom', 'spell', 'enchanted', 'mermaid',
      'سحر', 'أميرة', 'أمير', 'تنين', 'مملكة', 'ساحر', 'جنية'
    ];

    // Education keywords
    const eduKeywords = [
      'learn', 'school', 'teach', 'lesson', 'study', 'count', 'number',
      'alphabet', 'letter', 'science', 'math', 'shape', 'color',
      'تعلم', 'مدرسة', 'درس', 'حروف', 'أرقام', 'علم', 'رياضيات'
    ];

    // Adventure keywords
    const advKeywords = [
      'adventure', 'journey', 'explore', 'rocket', 'pirate', 'jungle',
      'space', 'mountain', 'sail', 'discover', 'hero', 'brave', 'quest',
      'مغامرة', 'رحلة', 'فضاء', 'استكشاف', 'بطل', 'شجاع'
    ];

    int score(List<String> kws) {
      int s = 0;
      for (final k in kws) {
        if (allText.contains(k)) s++;
      }
      return s;
    }

    final scoreFairy = score(fairyKeywords);
    final scoreEdu = score(eduKeywords);
    final scoreAdv = score(advKeywords);

    if (scoreFairy >= scoreEdu && scoreFairy >= scoreAdv && scoreFairy > 0) {
      return 'Fairy tales';
    }
    if (scoreEdu >= scoreAdv && scoreEdu > 0) return 'Education';
    if (scoreAdv > 0) return 'Adventure';

    // Default if no keywords match → Adventure (most common)
    return 'Adventure';
  }

  // Detect age group — use explicit, else default
  String detectAge(Map<String, dynamic> fav) {
    final explicit =
        (fav['ageGroup'] ?? fav['age'] ?? fav['ageRange'] ?? '').toString();
    if (explicit.isNotEmpty) return normalizeAgeLabel(explicit);

    // For old data without ageGroup, analyze text complexity
    String text = '';
    final pages = fav['pages'];
    if (pages is List && pages.isNotEmpty) {
      for (final p in pages.take(2)) {
        if (p is Map) text += ' ${p['text'] ?? ''}';
      }
    }

    // Simple heuristic: if sentences are short → 3-5, mid → 6-8, longer → 9-10
    if (text.isEmpty) return '6-8 years';
    final avgWordsPerSentence = text.split(RegExp(r'[.!?]'))
            .where((s) => s.trim().isNotEmpty)
            .map((s) => s.trim().split(' ').length)
            .fold<int>(0, (a, b) => a + b) /
        text.split(RegExp(r'[.!?]')).where((s) => s.trim().isNotEmpty).length
            .clamp(1, double.infinity);

    if (avgWordsPerSentence < 7) return '3-5 years';
    if (avgWordsPerSentence < 12) return '6-8 years';
    return '9-10 years';
  }

  // Detect length — use explicit, else use page count
  String detectLength(Map<String, dynamic> fav) {
    final explicit =
        (fav['length'] ?? fav['storyLength'] ?? '').toString();
    if (explicit.isNotEmpty) return normalizeLengthLabel(explicit);

    // Fallback: count pages
    final pages = fav['pages'];
    int pageCount = 0;
    if (pages is List) pageCount = pages.length;
    if (pages is Map) pageCount = pages.length;

    if (pageCount <= 3) return 'Short';
    if (pageCount <= 5) return 'Medium';
    return 'Long';
  }

  int extractCreatedAt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  int extractPagesCount(Map<String, dynamic> fav) {
    final pages = fav['pages'];
    if (pages is List) return pages.length;
    if (pages is Map) return pages.length;
    return 0;
  }

  Future<void> loadAll() async {
    setState(() => isLoading = true);

    try {
      final usersSnap = await FirebaseDatabase.instance.ref("users").get();

      int userCount = 0;
      int verifiedCount = 0;
      int totalFavouriteStories = 0;
      int totalPages = 0;

      final Map<String, int> signupsByDay = {};
      final Map<String, int> favouritesByDay = {};

      final now = DateTime.now();
      for (int i = 6; i >= 0; i--) {
        final d = DateTime(now.year, now.month, now.day - i);
        final key = '${d.day}/${d.month}';
        signupsByDay[key] = 0;
        favouritesByDay[key] = 0;
      }

      final Map<String, int> favouritesByTheme = {
        'Adventure': 0,
        'Education': 0,
        'Fairy tales': 0,
      };
      final Map<String, int> favouritesByAge = {
        '3-5 years': 0,
        '6-8 years': 0,
        '9-10 years': 0,
      };
      final Map<String, int> favouritesByLength = {
        'Short': 0,
        'Medium': 0,
        'Long': 0,
      };

      final Map<String, int> favouriteStoriesByTitle = {};
      final Map<String, int> storiesPerUser = {};
      final List<Map<String, dynamic>> recentUsers = [];

      if (usersSnap.exists && usersSnap.value != null) {
        final users = Map<String, dynamic>.from(usersSnap.value as Map);
        userCount = users.length;

        users.forEach((userId, userValue) {
          final userData = Map<String, dynamic>.from(userValue);

          if (userData["emailVerified"] == true) {
            verifiedCount++;
          }

          final createdAt = extractCreatedAt(userData["createdAt"]);

          recentUsers.add({
            "id": userId,
            "name": (userData["name"] ?? "Unknown").toString(),
            "email": (userData["email"] ?? "").toString(),
            "verified": userData["emailVerified"] == true,
            "createdAt": createdAt,
          });

          if (createdAt > 0) {
            final d = DateTime.fromMillisecondsSinceEpoch(createdAt);
            final signupKey = '${d.day}/${d.month}';
            if (signupsByDay.containsKey(signupKey)) {
              signupsByDay[signupKey] = (signupsByDay[signupKey] ?? 0) + 1;
            }
          }

          int currentUserStories = 0;
          final favs = userData["favourites"];

          if (favs is Map) {
            favs.forEach((favId, favValue) {
              if (favValue is! Map) return;

              final fav = Map<String, dynamic>.from(favValue);
              totalFavouriteStories++;
              currentUserStories++;

              // 🧠 SMART DETECTION
              final theme = detectTheme(fav);
              final age = detectAge(fav);
              final length = detectLength(fav);

              final title = (fav["title"] ?? "Untitled").toString().trim();
              final favCreatedAt = extractCreatedAt(fav["createdAt"]);
              final pagesCount = extractPagesCount(fav);

              totalPages += pagesCount;

              if (favouritesByTheme.containsKey(theme)) {
                favouritesByTheme[theme] = (favouritesByTheme[theme] ?? 0) + 1;
              }
              if (favouritesByAge.containsKey(age)) {
                favouritesByAge[age] = (favouritesByAge[age] ?? 0) + 1;
              }
              if (favouritesByLength.containsKey(length)) {
                favouritesByLength[length] =
                    (favouritesByLength[length] ?? 0) + 1;
              }

              favouriteStoriesByTitle[title] =
                  (favouriteStoriesByTitle[title] ?? 0) + 1;

              if (favCreatedAt > 0) {
                final d = DateTime.fromMillisecondsSinceEpoch(favCreatedAt);
                final favDayKey = '${d.day}/${d.month}';
                if (favouritesByDay.containsKey(favDayKey)) {
                  favouritesByDay[favDayKey] =
                      (favouritesByDay[favDayKey] ?? 0) + 1;
                }
              }
            });
          }

          storiesPerUser[(userData["name"] ?? "Unknown").toString()] =
              currentUserStories;
        });
      }

      recentUsers.sort(
        (a, b) => (b["createdAt"] as int).compareTo(a["createdAt"] as int),
      );

      final topFavouriteStories = favouriteStoriesByTitle.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final topUsersByStories = storiesPerUser.entries
          .where((e) => e.value > 0)
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final averagePages = totalFavouriteStories == 0
          ? 0.0
          : totalPages / totalFavouriteStories;

      if (!mounted) return;

      setState(() {
        stats = {
          'users': userCount,
          'verifiedUsers': verifiedCount,
          'unverifiedUsers': userCount - verifiedCount,
          'stories': totalFavouriteStories,
          'favourites': totalFavouriteStories,
          'averagePages': averagePages,
          'favouritesByTheme': favouritesByTheme,
          'favouritesByAge': favouritesByAge,
          'favouritesByLength': favouritesByLength,
          'topFavouriteStories': topFavouriteStories.take(5).toList(),
          'topUsersByStories': topUsersByStories.take(5).toList(),
          'signupsByDay': signupsByDay,
          'favouritesByDay': favouritesByDay,
          'recentUsers': recentUsers.take(10).toList(),
        };
        touchedPieIndex = -1;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load report: $e')),
      );
    }
  }

  Future<void> exportReport() async {
    final buffer = StringBuffer();
    buffer.writeln('📊 AI Story Generator — Admin Report');
    buffer.writeln('Generated: ${DateTime.now()}');
    buffer.writeln('═══════════════════════════════════');
    buffer.writeln('');
    buffer.writeln('👥 USERS');
    buffer.writeln('  Total: ${stats['users']}');
    buffer.writeln('  Verified: ${stats['verifiedUsers']}');
    buffer.writeln('  Unverified: ${stats['unverifiedUsers']}');
    buffer.writeln('');
    buffer.writeln('📚 SAVED USER STORIES');
    buffer.writeln('  Total Saved Stories: ${stats['stories']}');
    buffer.writeln(
        '  Average Pages: ${(stats['averagePages'] as double?)?.toStringAsFixed(1) ?? '0.0'}');
    buffer.writeln('');
    buffer.writeln('🎨 FAVOURITES BY THEME');
    (stats['favouritesByTheme'] as Map<String, int>).forEach((k, v) {
      buffer.writeln('  $k: $v');
    });
    buffer.writeln('');
    buffer.writeln('👶 FAVOURITES BY AGE GROUP');
    (stats['favouritesByAge'] as Map<String, int>).forEach((k, v) {
      buffer.writeln('  $k: $v');
    });
    buffer.writeln('');
    buffer.writeln('📏 FAVOURITES BY LENGTH');
    (stats['favouritesByLength'] as Map<String, int>).forEach((k, v) {
      buffer.writeln('  $k: $v');
    });
    buffer.writeln('');
    buffer.writeln('🏆 TOP FAVOURITE STORIES');
    final topStories =
        stats['topFavouriteStories'] as List<MapEntry<String, int>>;
    for (final item in topStories) {
      buffer.writeln('  ${item.key}: ${item.value}');
    }
    buffer.writeln('');
    buffer.writeln('═══════════════════════════════════');
    buffer.writeln('✨ AI Story Generator for Kids');

    await Share.share(buffer.toString(), subject: 'Admin Report');
  }

  Widget kpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 10),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(title,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget sectionTitle(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.brandBlue),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget chartCard(Widget child, {double height = 240}) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: context.isDark ? Border.all(color: Colors.white12) : null,
        boxShadow: context.isDark
            ? null
            : const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: child,
    );
  }

  Widget buildThemePie() {
    final data = stats['favouritesByTheme'] as Map<String, int>;
    final total = data.values.fold<int>(0, (a, b) => a + b);

    if (total == 0) {
      return Center(
        child: Text('No data yet',
            style: TextStyle(color: context.textSecondary)),
      );
    }

    final colors = {
      'Adventure': Colors.orange,
      'Education': Colors.green,
      'Fairy tales': Colors.purple,
    };

    final entries = data.entries.where((e) => e.value > 0).toList();

    final sections = List.generate(entries.length, (i) {
      final e = entries[i];
      final isTouched = i == touchedPieIndex;
      final pct = (e.value / total * 100);
      return PieChartSectionData(
        color: colors[e.key] ?? Colors.grey,
        value: e.value.toDouble(),
        title: '${pct.toStringAsFixed(0)}%',
        radius: isTouched ? 75 : 65,
        titleStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: PieChart(
            PieChartData(
              sections: sections,
              sectionsSpace: 3,
              centerSpaceRadius: 30,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.touchedSection == null) {
                      touchedPieIndex = -1;
                      return;
                    }
                    touchedPieIndex =
                        response.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors[e.key] ?? Colors.grey,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${e.key}\n${e.value}',
                        style: TextStyle(
                            fontSize: 12, color: context.textPrimary),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBarChart(Map<String, int> data, List<Color> colors) {
    final keys = data.keys.toList();
    final maxY = data.values.isEmpty
        ? 1.0
        : (data.values.reduce((a, b) => a > b ? a : b) + 2).toDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(enabled: true),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= keys.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    keys[idx],
                    style: TextStyle(
                        fontSize: 10, color: context.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style:
                    TextStyle(fontSize: 11, color: context.textSecondary),
              ),
            ),
          ),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(keys.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: data[keys[i]]!.toDouble(),
                color: colors[i % colors.length],
                width: 22,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget buildAgeBars() {
    return _buildBarChart(
      stats['favouritesByAge'] as Map<String, int>,
      [Colors.blue, Colors.teal, Colors.indigo],
    );
  }

  Widget buildLengthBars() {
    return _buildBarChart(
      stats['favouritesByLength'] as Map<String, int>,
      [Colors.deepPurple, Colors.pink, Colors.amber],
    );
  }

  Widget buildSignupsLine() {
    final data = stats['signupsByDay'] as Map<String, int>;
    final keys = data.keys.toList();
    final values = data.values.toList();

    if (values.every((v) => v == 0)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No signup data yet',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textSecondary),
          ),
        ),
      );
    }

    final maxY = (values.reduce((a, b) => a > b ? a : b) + 1).toDouble();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (keys.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= keys.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    keys[idx],
                    style: TextStyle(
                        fontSize: 10, color: context.textSecondary),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style:
                    TextStyle(fontSize: 11, color: context.textSecondary),
              ),
            ),
          ),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(values.length, (i) {
              return FlSpot(i.toDouble(), values[i].toDouble());
            }),
            isCurved: true,
            color: AppColors.brandBlue,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.brandBlue.withOpacity(0.15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: context.isDark ? Border.all(color: Colors.white12) : null,
        boxShadow: context.isDark
            ? null
            : const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: child,
    );
  }

  Widget buildTopFavouriteStories() {
    final items =
        stats['topFavouriteStories'] as List<MapEntry<String, int>>? ?? [];

    if (items.isEmpty) {
      return _listCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text('No favourite stories yet',
                style: TextStyle(color: context.textSecondary)),
          ),
        ),
      );
    }

    return _listCard(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: context.dividerC),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.pink.shade50,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                    color: Colors.pink.shade700, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              item.key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.textPrimary),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.pink.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${item.value} fav',
                style: TextStyle(
                  color: Colors.pink.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildTopUsers() {
    final items =
        stats['topUsersByStories'] as List<MapEntry<String, int>>? ?? [];

    if (items.isEmpty) {
      return _listCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text('No user story data yet',
                style: TextStyle(color: context.textSecondary)),
          ),
        ),
      );
    }

    return _listCard(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: context.dividerC),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade50,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                    color: Colors.blue.shade700, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              item.key,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.textPrimary),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${item.value} stories',
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildRecentActivity() {
    final users = stats['recentUsers'] as List<Map<String, dynamic>>;

    if (users.isEmpty) {
      return _listCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text('No recent users',
                style: TextStyle(color: context.textSecondary)),
          ),
        ),
      );
    }

    return _listCard(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: users.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: context.dividerC),
        itemBuilder: (context, index) {
          final user = users[index];
          final verified = user["verified"] == true;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  verified ? Colors.green.shade100 : Colors.orange.shade100,
              child: Icon(
                verified ? Icons.verified_user : Icons.warning_amber,
                color: verified ? Colors.green : Colors.orange,
                size: 20,
              ),
            ),
            title: Text(
              user["name"].toString(),
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: context.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              user["email"].toString(),
              style: TextStyle(fontSize: 12, color: context.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: verified ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                verified ? 'Verified' : 'Pending',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: verified
                      ? Colors.green.shade800
                      : Colors.orange.shade800,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avgPages =
        (stats['averagePages'] as double?)?.toStringAsFixed(1) ?? '0.0';

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: const Text("Story Report"),
        actions: [
          if (!isLoading)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: exportReport,
              tooltip: 'Export Report',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadAll,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadAll,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: kpiCard(
                          title: 'Total Users',
                          value: '${stats['users']}',
                          icon: Icons.group,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: kpiCard(
                          title: 'Verified',
                          value: '${stats['verifiedUsers']}',
                          icon: Icons.verified_user,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: kpiCard(
                          title: 'Saved Stories',
                          value: '${stats['stories']}',
                          icon: Icons.menu_book,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: kpiCard(
                          title: 'Avg Pages',
                          value: avgPages,
                          icon: Icons.auto_stories,
                          color: Colors.pink,
                        ),
                      ),
                    ],
                  ),
                  sectionTitle('Favourite Stories by Theme', Icons.palette),
                  chartCard(buildThemePie(), height: 230),
                  sectionTitle('Favourite Stories by Age Group', Icons.child_care),
                  chartCard(buildAgeBars()),
                  sectionTitle('Favourite Stories by Length', Icons.straighten),
                  chartCard(buildLengthBars()),
                  sectionTitle('User Signups (Last 7 Days)', Icons.trending_up),
                  chartCard(buildSignupsLine()),
                  sectionTitle('Top Favourite Stories', Icons.favorite),
                  buildTopFavouriteStories(),
                  sectionTitle('Top Users by Saved Stories', Icons.leaderboard),
                  buildTopUsers(),
                  sectionTitle('Recent Users', Icons.history),
                  buildRecentActivity(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}