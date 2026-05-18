import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'favourite_story_page.dart';
import 'theme_service.dart';

class StoryListAdmin extends StatefulWidget {
  const StoryListAdmin({super.key});

  @override
  State<StoryListAdmin> createState() => _StoryListAdminState();
}

class _StoryListAdminState extends State<StoryListAdmin> {
  String searchText = '';
  bool isLoading = true;
  List<_AdminStoryItem> allStories = [];

  @override
  void initState() {
    super.initState();
    loadAllStories();
  }

  // ====== LOAD EVERY USER'S FAVOURITES ======
  Future<void> loadAllStories() async {
    setState(() => isLoading = true);
    try {
      final snap = await FirebaseDatabase.instance.ref("users").get();
      final List<_AdminStoryItem> list = [];

      if (snap.exists && snap.value != null) {
        final users = Map<String, dynamic>.from(snap.value as Map);

        users.forEach((userId, userValue) {
          final userData = Map<String, dynamic>.from(userValue);
          final userName = (userData["name"] ?? "Unknown").toString();
          final userEmail = (userData["email"] ?? "").toString();

          final favs = userData["favourites"];
          if (favs is Map) {
            favs.forEach((favId, favValue) {
              final fav = Map<String, dynamic>.from(favValue);
              final rawPages = fav["pages"] as List<dynamic>? ?? [];
              final pages = rawPages.map((p) {
                final map = Map<String, dynamic>.from(p);
                return StoryPageData(
                  emoji: (map["emoji"] ?? "📖").toString(),
                  text: (map["text"] ?? "").toString(),
                  imagePrompt: (map["imagePrompt"] ?? "").toString(),
                  imageUrl: (map["imageUrl"] ?? "").toString(),
                );
              }).toList();

              list.add(_AdminStoryItem(
                userId: userId,
                favId: favId.toString(),
                userName: userName,
                userEmail: userEmail,
                title: (fav["title"] ?? "Untitled").toString(),
                subtitle: (fav["subtitle"] ?? "").toString(),
                pages: pages,
                createdAt: (fav["createdAt"] is int)
                    ? fav["createdAt"] as int
                    : 0,
              ));
            });
          }
        });
      }

      // Newest first
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (!mounted) return;
      setState(() {
        allStories = list;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load: $e')),
      );
    }
  }

  Future<void> deleteStory(_AdminStoryItem item) async {
    try {
      await FirebaseDatabase.instance
          .ref("users/${item.userId}/favourites/${item.favId}")
          .remove();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Story deleted")),
      );
      await loadAllStories();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  List<_AdminStoryItem> get filteredStories {
    if (searchText.isEmpty) return allStories;
    final q = searchText.toLowerCase();
    return allStories.where((s) {
      return s.title.toLowerCase().contains(q) ||
          s.subtitle.toLowerCase().contains(q) ||
          s.userName.toLowerCase().contains(q) ||
          s.userEmail.toLowerCase().contains(q);
    }).toList();
  }

  Widget _buildThumb(_AdminStoryItem item) {
    final url =
        item.pages.isNotEmpty ? item.pages.first.imageUrl : '';
    if (url.isEmpty) {
      return Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: const Color(0xffd9a3f7)
              .withOpacity(context.isDark ? 0.3 : 1.0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            item.pages.isNotEmpty ? item.pages.first.emoji : '📖',
            style: const TextStyle(fontSize: 26),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: url,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        placeholder: (context, _) => Container(
          width: 60,
          height: 60,
          color: context.isDark ? Colors.white12 : Colors.blue.shade50,
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, _, __) => Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xffd9a3f7)
                .withOpacity(context.isDark ? 0.3 : 1.0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              item.pages.isNotEmpty ? item.pages.first.emoji : '📖',
              style: const TextStyle(fontSize: 26),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(int ms) {
    if (ms == 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final stories = filteredStories;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: const Text("All User Stories"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadAllStories,
          ),
        ],
      ),
      body: Column(
        children: [
          // Header summary
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.brandBlue, AppColors.brandBlueDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.library_books,
                    color: Colors.white, size: 32),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${allStories.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Total stories saved by users',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Container(
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: context.isDark
                    ? Border.all(color: Colors.white12)
                    : null,
              ),
              child: TextField(
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: "Search by title, theme, or user...",
                  hintStyle: TextStyle(color: context.textSecondary),
                  prefixIcon:
                      Icon(Icons.search, color: AppColors.brandBlue),
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 14, horizontal: 12),
                ),
                onChanged: (value) {
                  setState(() {
                    searchText = value.toLowerCase().trim();
                  });
                },
              ),
            ),
          ),

          if (!isLoading && searchText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.filter_list,
                      size: 16, color: context.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '${stories.length} match${stories.length == 1 ? "" : "es"}',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

          // List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : stories.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book_outlined,
                                size: 80, color: context.textSecondary),
                            const SizedBox(height: 16),
                            Text(
                              searchText.isNotEmpty
                                  ? 'No stories match search'
                                  : 'No stories yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: context.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              searchText.isNotEmpty
                                  ? 'Try a different keyword'
                                  : 'Stories will appear as users save favourites',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: loadAllStories,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: stories.length,
                          itemBuilder: (context, index) {
                            final item = stories[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => StoryReaderPage(
                                        title: item.title,
                                        subtitle: item.subtitle,
                                        pages: item.pages,
                                      ),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildThumb(item),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: context.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            if (item.subtitle.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                item.subtitle,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      context.textSecondary,
                                                ),
                                                maxLines: 2,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ],
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Icon(Icons.person,
                                                    size: 12,
                                                    color: context
                                                        .textSecondary),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    item.userName,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: context
                                                          .textSecondary,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow
                                                        .ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                Icon(Icons.menu_book,
                                                    size: 12,
                                                    color: context
                                                        .textSecondary),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${item.pages.length} pages',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: context
                                                        .textSecondary,
                                                  ),
                                                ),
                                                if (item.createdAt > 0) ...[
                                                  const SizedBox(width: 10),
                                                  Icon(Icons.calendar_today,
                                                      size: 11,
                                                      color: context
                                                          .textSecondary),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    _formatDate(
                                                        item.createdAt),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: context
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.visibility,
                                                color: AppColors.brandBlue),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      StoryReaderPage(
                                                    title: item.title,
                                                    subtitle: item.subtitle,
                                                    pages: item.pages,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                color: Colors.red),
                                            onPressed: () {
                                              showDialog(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                  title: const Text(
                                                      "Delete Story"),
                                                  content: Text(
                                                    "Delete \"${item.title}\" from ${item.userName}'s favourites?",
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(ctx),
                                                      child: const Text(
                                                          "Cancel"),
                                                    ),
                                                    TextButton(
                                                      onPressed: () async {
                                                        Navigator.pop(ctx);
                                                        await deleteStory(
                                                            item);
                                                      },
                                                      child: const Text(
                                                        "Delete",
                                                        style: TextStyle(
                                                            color:
                                                                Colors.red),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _AdminStoryItem {
  final String userId;
  final String favId;
  final String userName;
  final String userEmail;
  final String title;
  final String subtitle;
  final List<StoryPageData> pages;
  final int createdAt;

  _AdminStoryItem({
    required this.userId,
    required this.favId,
    required this.userName,
    required this.userEmail,
    required this.title,
    required this.subtitle,
    required this.pages,
    required this.createdAt,
  });
}