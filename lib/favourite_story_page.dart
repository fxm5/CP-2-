import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import 'database_user.dart';
import 'app_localizations.dart';
import 'notification_service.dart';
import 'offline_storage_service.dart';
import 'parental_service.dart';
import 'qr_scan_page.dart';
import 'qr_share_page.dart';
import 'theme_service.dart';

class StoryPageData {
  final String emoji;
  final String text;
  final String imagePrompt;
  final String imageUrl;
  final String localImagePath;

  const StoryPageData({
    required this.emoji,
    required this.text,
    this.imagePrompt = '',
    this.imageUrl = '',
    this.localImagePath = '',
  });
}

class FavouriteStoryItem {
  final String id;
  final String title;
  final String subtitle;
  final List<StoryPageData> pages;
  bool isOfflineAvailable;

  FavouriteStoryItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pages,
    this.isOfflineAvailable = false,
  });
}

class FavouriteStoriesStore {
  static final List<FavouriteStoryItem> _stories = [];
  static List<FavouriteStoryItem> get stories => _stories;
  static void addStory(dynamic story) {}
}

bool isArabicText(String text) {
  final arabicRegex = RegExp(r'[\u0600-\u06FF]');
  return arabicRegex.hasMatch(text);
}

String buildShareText({
  required String title,
  required String subtitle,
  required List<StoryPageData> pages,
}) {
  final buffer = StringBuffer();
  buffer.writeln('📖 $title');
  if (subtitle.isNotEmpty) buffer.writeln(subtitle);
  buffer.writeln('');
  buffer.writeln('─────────────────');
  buffer.writeln('');
  for (int i = 0; i < pages.length; i++) {
    final page = pages[i];
    buffer.writeln('${page.emoji}');
    buffer.writeln(page.text);
    buffer.writeln('');
  }
  buffer.writeln('─────────────────');
  buffer.writeln('✨ AI Story Generator for Kids');
  return buffer.toString();
}

class FavouriteStoryPage extends StatefulWidget {
  const FavouriteStoryPage({super.key});

  @override
  State<FavouriteStoryPage> createState() => _FavouriteStoryPageState();
}

class _FavouriteStoryPageState extends State<FavouriteStoryPage> {
  bool isLoading = true;
  bool isOnline = true;
  List<FavouriteStoryItem> favourites = [];
  Set<String> downloadingIds = {};

  final TextEditingController searchController = TextEditingController();
  String searchText = '';
  String selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    checkConnectivity();
    loadFavourites();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    setState(() {
      isOnline = !result.contains(ConnectivityResult.none);
    });
  }

  Future<void> loadFavourites() async {
    setState(() => isLoading = true);

    try {
      List<FavouriteStoryItem> loaded = [];

      if (isOnline) {
        final data = await UserDatabaseService().getFavouriteStories();
        for (final item in data) {
          final rawPages = item["pages"] as List<dynamic>? ?? [];
          final pages = rawPages.map((page) {
            final map = Map<String, dynamic>.from(page);
            return StoryPageData(
              emoji: (map["emoji"] ?? "📖").toString(),
              text: (map["text"] ?? "").toString(),
              imagePrompt: (map["imagePrompt"] ?? "").toString(),
              imageUrl: (map["imageUrl"] ?? "").toString(),
              localImagePath: '',
            );
          }).toList();

          final id = item["id"].toString();
          final isOffline = await OfflineStorageService().isStoryOffline(id);

          loaded.add(FavouriteStoryItem(
            id: id,
            title: (item["title"] ?? "Untitled").toString(),
            subtitle: (item["subtitle"] ?? "").toString(),
            pages: pages,
            isOfflineAvailable: isOffline,
          ));
        }
      } else {
        final data = await OfflineStorageService().loadAllOfflineStories();
        for (final item in data) {
          final rawPages = item["pages"] as List<dynamic>? ?? [];
          final pages = rawPages.map((page) {
            final map = Map<String, dynamic>.from(page);
            return StoryPageData(
              emoji: (map["emoji"] ?? "📖").toString(),
              text: (map["text"] ?? "").toString(),
              imagePrompt: (map["imagePrompt"] ?? "").toString(),
              imageUrl: (map["imageUrl"] ?? "").toString(),
              localImagePath: (map["localImagePath"] ?? "").toString(),
            );
          }).toList();

          loaded.add(FavouriteStoryItem(
            id: item["id"].toString(),
            title: (item["title"] ?? "Untitled").toString(),
            subtitle: (item["subtitle"] ?? "").toString(),
            pages: pages,
            isOfflineAvailable: true,
          ));
        }
      }

      setState(() => favourites = loaded);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load: $e')),
      );
    }
    setState(() => isLoading = false);
  }

  Future<void> deleteFavourite(String id) async {
    final locked = await ParentalService().isFavDeleteLocked();
    if (locked) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'lock_fav_delete'))),
      );
      return;
    }

    try {
      if (isOnline) {
        await UserDatabaseService().deleteFavouriteStory(id);
      }
      await OfflineStorageService().deleteOfflineStory(id);
      await loadFavourites();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'favourite_deleted'))),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  Future<void> downloadForOffline(FavouriteStoryItem item) async {
    setState(() => downloadingIds.add(item.id));
    final pagesData = item.pages
        .map((p) => {
              'emoji': p.emoji,
              'text': p.text,
              'imagePrompt': p.imagePrompt,
              'imageUrl': p.imageUrl,
            })
        .toList();

    final success = await OfflineStorageService().saveStoryOffline(
      storyId: item.id,
      title: item.title,
      subtitle: item.subtitle,
      pages: pagesData,
    );

    if (!mounted) return;
    setState(() => downloadingIds.remove(item.id));

    if (success) {
      await loadFavourites();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'offline_saved'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'offline_save_failed'))),
      );
    }
  }

  Future<void> removeOfflineCopy(String id) async {
    await OfflineStorageService().deleteOfflineStory(id);
    await loadFavourites();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'offline_removed'))),
    );
  }

  Future<void> shareFavourite(FavouriteStoryItem item) async {
    try {
      final shareText = buildShareText(
        title: item.title,
        subtitle: item.subtitle,
        pages: item.pages,
      );
      await Share.share(shareText, subject: item.title);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share: $e')),
      );
    }
  }

  List<FavouriteStoryItem> getFilteredStories() {
    List<FavouriteStoryItem> result = favourites.where((story) {
      if (searchText.isEmpty) return true;
      final lowerSearch = searchText.toLowerCase();
      return story.title.toLowerCase().contains(lowerSearch) ||
          story.subtitle.toLowerCase().contains(lowerSearch);
    }).toList();

    if (selectedFilter == 'A-Z') {
      result.sort((a, b) =>
          a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (selectedFilter == 'Z-A') {
      result.sort((a, b) =>
          b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    } else if (selectedFilter == 'Recent') {
      result = result.reversed.toList();
    }
    return result;
  }

  Widget buildFavouriteThumb(FavouriteStoryItem item) {
    final firstPage = item.pages.isNotEmpty ? item.pages.first : null;
    final localPath = firstPage?.localImagePath ?? '';
    final urlPath = firstPage?.imageUrl ?? '';

    if (localPath.isNotEmpty && File(localPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(File(localPath),
            width: 56, height: 56, fit: BoxFit.cover),
      );
    }

    if (urlPath.isNotEmpty && isOnline) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: urlPath,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            width: 56,
            height: 56,
            color: context.isDark ? Colors.white12 : Colors.blue.shade50,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          errorWidget: (context, url, error) => _emojiThumb(item),
        ),
      );
    }
    return _emojiThumb(item);
  }

  Widget _emojiThumb(FavouriteStoryItem item) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.brandPurple.withOpacity(context.isDark ? 0.3 : 1.0),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          item.pages.isNotEmpty ? item.pages.first.emoji : '📖',
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }

  Widget buildConnectionBanner() {
    if (isOnline) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
      color: context.isDark
          ? Colors.orange.withOpacity(0.2)
          : Colors.orange.shade100,
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: Colors.orange, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(context, 'showing_offline'),
              style: TextStyle(
                color: context.isDark ? Colors.orange.shade200 : Colors.orange.shade900,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 18),
            color: context.isDark ? Colors.orange.shade200 : Colors.orange.shade900,
            onPressed: () async {
              await checkConnectivity();
              await loadFavourites();
            },
          ),
        ],
      ),
    );
  }

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Container(
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: context.isDark ? Border.all(color: Colors.white12) : null,
          boxShadow: context.isDark ? null : const [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: TextField(
          controller: searchController,
          style: TextStyle(color: context.textPrimary),
          onChanged: (value) => setState(() => searchText = value.trim()),
          decoration: InputDecoration(
            hintText: tr(context, 'search_favourites'),
            hintStyle: TextStyle(color: context.textSecondary),
            prefixIcon: Icon(Icons.search, color: AppColors.brandBlue),
            suffixIcon: searchText.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: context.textSecondary),
                    onPressed: () {
                      setState(() {
                        searchController.clear();
                        searchText = '';
                      });
                    },
                  )
                : null,
            filled: false,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          ),
        ),
      ),
    );
  }

  Widget buildFilterChip(String label, IconData icon) {
    final bool isSelected = selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => selectedFilter = label),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.brandBlue : context.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: isSelected ? AppColors.brandBlue : context.dividerC),
          ),
          child: Row(
            children: [
              Icon(icon,
                  size: 16,
                  color: isSelected ? Colors.white : context.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : context.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildFilterRow() {
    return SizedBox(
      height: 45,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          buildFilterChip('All', Icons.apps),
          buildFilterChip('Recent', Icons.access_time),
          buildFilterChip('A-Z', Icons.arrow_upward),
          buildFilterChip('Z-A', Icons.arrow_downward),
        ],
      ),
    );
  }

  Widget buildResultCounter(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.menu_book, size: 16, color: context.textSecondary),
          const SizedBox(width: 6),
          Text(
            '$count ${count == 1 ? tr(context, 'story_found') : tr(context, 'stories_found')}',
            style: TextStyle(
              color: context.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    final bool isSearching = searchText.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSearching ? Icons.search_off : Icons.favorite_border,
                size: 80, color: context.textSecondary),
            const SizedBox(height: 16),
            Text(
              isSearching
                  ? '${tr(context, 'no_match')} "$searchText"'
                  : tr(context, 'no_favourites'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isSearching
                  ? tr(context, 'try_different')
                  : tr(context, 'no_favourites_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: context.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCardActions(FavouriteStoryItem item) {
    final isDownloading = downloadingIds.contains(item.id);

    if (isDownloading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.isOfflineAvailable)
          IconButton(
            icon: const Icon(Icons.offline_pin, color: Colors.green),
            tooltip: tr(context, 'remove_offline'),
            onPressed: () => removeOfflineCopy(item.id),
          )
        else if (isOnline)
          IconButton(
            icon: Icon(Icons.download_for_offline, color: AppColors.brandBlue),
            tooltip: tr(context, 'download_offline'),
            onPressed: () => downloadForOffline(item),
          ),
        IconButton(
          icon: const Icon(Icons.share, color: Colors.green),
          onPressed: () => shareFavourite(item),
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => deleteFavourite(item.id),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = getFilteredStories();

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(tr(context, 'favourite_story')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await checkConnectivity();
              await loadFavourites();
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                buildConnectionBanner(),
                buildSearchBar(),
                if (favourites.isNotEmpty) buildFilterRow(),
                if (favourites.isNotEmpty)
                  buildResultCounter(filteredList.length),
                Expanded(
                  child: filteredList.isEmpty
                      ? buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            final item = filteredList[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                contentPadding:
                                    const EdgeInsets.fromLTRB(10, 6, 0, 6),
                                leading: buildFavouriteThumb(item),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: context.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (item.isOfflineAvailable) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(
                                              context.isDark ? 0.25 : 0.18),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.offline_pin,
                                                size: 12,
                                                color: context.isDark
                                                    ? Colors.green.shade200
                                                    : Colors.green.shade800),
                                            const SizedBox(width: 3),
                                            Text(
                                              tr(context, 'offline_ready'),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: context.isDark
                                                    ? Colors.green.shade200
                                                    : Colors.green.shade800,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  item.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: context.textSecondary),
                                ),
                                trailing: buildCardActions(item),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => StoryReaderPage(
                                        title: item.title,
                                        subtitle: item.subtitle,
                                        pages: item.pages,
                                      ),
                                    ),
                                  );
                                  await loadFavourites();
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brandBlue,
        icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
        label: Text(tr(context, 'scan_qr'),
            style: const TextStyle(color: Colors.white)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const QrScanPage()),
          );
        },
      ),
    );
  }
}

class StoryReaderPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<StoryPageData> pages;
  final String? languageCode;

  const StoryReaderPage({
    super.key,
    required this.title,
    required this.pages,
    this.subtitle = '',
    this.languageCode,
  });

  @override
  State<StoryReaderPage> createState() => _StoryReaderPageState();
}

class _StoryReaderPageState extends State<StoryReaderPage> {
  int pageIndex = 0;
  final FlutterTts flutterTts = FlutterTts();
  bool isSpeaking = false;
  final Set<int> _failedImages = {};

  @override
  void initState() {
    super.initState();
    initTts();
  }

  Future<void> initTts() async {
    String ttsLang = 'en-US';
    if (widget.languageCode == 'ar') {
      ttsLang = 'ar-SA';
    } else if (widget.pages.isNotEmpty &&
        isArabicText(widget.pages.first.text)) {
      ttsLang = 'ar-SA';
    }

    await flutterTts.setLanguage(ttsLang);
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.45);
    await flutterTts.setVolume(1.0);

    flutterTts.setStartHandler(() {
      if (mounted) setState(() => isSpeaking = true);
    });
    flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => isSpeaking = false);
    });
    flutterTts.setErrorHandler((msg) {
      if (mounted) setState(() => isSpeaking = false);
    });
    flutterTts.setCancelHandler(() {
      if (mounted) setState(() => isSpeaking = false);
    });
  }

  Future<void> speakCurrentPage() async {
    final text = widget.pages[pageIndex].text;
    await flutterTts.stop();
    await flutterTts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await flutterTts.stop();
    if (mounted) setState(() => isSpeaking = false);
  }

  Future<void> toggleSpeaker() async {
    if (isSpeaking) {
      await stopSpeaking();
    } else {
      await speakCurrentPage();
    }
  }

  Future<void> nextPage() async {
    if (pageIndex < widget.pages.length - 1) {
      await stopSpeaking();
      setState(() => pageIndex++);
    }
  }

  Future<void> prevPage() async {
    if (pageIndex > 0) {
      await stopSpeaking();
      setState(() => pageIndex--);
    }
  }

  Future<void> shareThisStory() async {
    try {
      final shareText = buildShareText(
        title: widget.title,
        subtitle: widget.subtitle,
        pages: widget.pages,
      );
      await Share.share(shareText, subject: widget.title);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share: $e')),
      );
    }
  }

  Future<void> shareCurrentPage() async {
    try {
      final page = widget.pages[pageIndex];
      final text =
          '${page.emoji} ${widget.title} — ${pageIndex + 1}\n\n${page.text}\n\n✨ AI Story Generator for Kids';
      await Share.share(text, subject: widget.title);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share: $e')),
      );
    }
  }

  IconData iconFromEmoji(String emoji) {
    switch (emoji) {
      case '🚀':
        return Icons.rocket_launch;
      case '🌟':
        return Icons.star;
      case '🎉':
        return Icons.celebration;
      case '🧚':
        return Icons.auto_fix_high;
      case '📚':
        return Icons.menu_book;
      case '🦁':
        return Icons.pets;
      default:
        return Icons.auto_stories;
    }
  }

  Widget _fallbackBox(StoryPageData page) {
    return Container(
      height: 240,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.brandPink.withOpacity(context.isDark ? 0.3 : 1.0),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(iconFromEmoji(page.emoji),
          size: 110, color: Colors.deepOrange),
    );
  }

  Widget buildPageImage(StoryPageData page) {
    if (_failedImages.contains(pageIndex)) return _fallbackBox(page);

    if (page.localImagePath.isNotEmpty &&
        File(page.localImagePath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.file(File(page.localImagePath),
            height: 240, width: double.infinity, fit: BoxFit.cover),
      );
    }

    if (page.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CachedNetworkImage(
          imageUrl: page.imageUrl,
          height: 240,
          width: double.infinity,
          fit: BoxFit.cover,
          fadeInDuration: const Duration(milliseconds: 250),
          placeholder: (context, url) => Container(
            height: 240,
            decoration: BoxDecoration(
              color: AppColors.brandPink.withOpacity(context.isDark ? 0.3 : 1.0),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(
                  widget.languageCode == 'ar'
                      ? 'جاري إنشاء الرسمة...'
                      : 'Loading illustration...',
                  style: TextStyle(color: context.textSecondary),
                ),
              ],
            ),
          ),
          errorWidget: (context, url, error) => _fallbackBox(page),
        ),
      );
    }
    return _fallbackBox(page);
  }

  @override
  void dispose() {
    flutterTts.stop();
    if (pageIndex >= widget.pages.length - 1 && widget.pages.length > 1) {
      NotificationService().showStoryCompletionNotification(
        title: '🎊 Great job!',
        body: 'You finished "${widget.title}". Amazing reading!',
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.pages[pageIndex];

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.share),
            onSelected: (value) {
              if (value == 'full') {
                shareThisStory();
              } else if (value == 'page') {
                shareCurrentPage();
              } else if (value == 'qr') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QrSharePage(
                      title: widget.title,
                      subtitle: widget.subtitle,
                      pages: widget.pages,
                    ),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'full',
                child: Row(
                  children: [
                    Icon(Icons.menu_book, color: AppColors.brandBlue),
                    const SizedBox(width: 10),
                    Text(tr(context, 'share_full_story')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'page',
                child: Row(
                  children: [
                    const Icon(Icons.description, color: Colors.green),
                    const SizedBox(width: 10),
                    Text(tr(context, 'share_this_page')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'qr',
                child: Row(
                  children: [
                    const Icon(Icons.qr_code, color: Colors.purple),
                    const SizedBox(width: 10),
                    Text(tr(context, 'qr_share_title')),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            onPressed: toggleSpeaker,
            icon: Icon(isSpeaking ? Icons.stop_circle : Icons.volume_up),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              buildPageImage(page),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    onPressed: prevPage,
                    icon: const Icon(Icons.arrow_back),
                    color: AppColors.brandBlue,
                  ),
                  const Spacer(),
                  Text(
                    '${pageIndex + 1} / ${widget.pages.length}',
                    style: TextStyle(color: context.textPrimary),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: nextPage,
                    icon: const Icon(Icons.arrow_forward),
                    color: AppColors.brandBlue,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: toggleSpeaker,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isSpeaking ? Colors.red : AppColors.brandBlue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: Icon(isSpeaking ? Icons.stop : Icons.volume_up),
                      label: Text(isSpeaking
                          ? tr(context, 'stop')
                          : tr(context, 'play_audio')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: shareThisStory,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.share),
                      label: Text(tr(context, 'share')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    page.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.5,
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}