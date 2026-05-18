import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'favourite_story_page.dart';
import 'account_page.dart';
import 'chat_page.dart';
import 'SelectionProfilePage.dart';
import 'database_user.dart';
import 'app_localizations.dart';
import 'qr_share_page.dart';

class GeneratedStoriesPage extends StatefulWidget {
  final String age;
  final String length;
  final String theme;
  final String languageCode;

  const GeneratedStoriesPage({
    super.key,
    required this.age,
    required this.length,
    required this.theme,
    this.languageCode = 'en',
  });

  @override
  State<GeneratedStoriesPage> createState() => _GeneratedStoriesPageState();
}

class _GeneratedStoriesPageState extends State<GeneratedStoriesPage> {
  static const String geminiApiKey = 'AIzaSyAFLr1NU4xEDZwvp2-49nwJ7XdBeDrqLLU';
  static const String geminiModel = 'gemini-2.5-flash-lite';

  bool isLoading = true;
  bool isFavourite = false;
  bool isSavingFavourite = false;
  String errorMessage = '';
  StoryResult? story;

  String loadingStage = 'story';
  int imagesLoaded = 0;
  int totalImages = 0;

  @override
  void initState() {
    super.initState();
    generateStory();
  }

  static String buildImageUrl(String prompt, {int seed = 0}) {
    final styledPrompt =
        '$prompt, children book illustration, colorful, cute cartoon, simple, friendly';
    final encoded = Uri.encodeComponent(styledPrompt);
    final seedParam = seed > 0 ? '&seed=$seed' : '';
    return 'https://image.pollinations.ai/prompt/$encoded?width=384&height=384&model=flux&nologo=true$seedParam';
  }

  Future<void> _downloadAllImagesAndWait(List<StoryPageData> pages) async {
    totalImages = pages.where((p) => p.imageUrl.isNotEmpty).length;
    imagesLoaded = 0;

    if (totalImages == 0) return;

    final futures = <Future<void>>[];

    for (final page in pages) {
      if (page.imageUrl.isEmpty) continue;

      final future = precacheImage(
        CachedNetworkImageProvider(page.imageUrl),
        context,
        onError: (e, s) {},
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () {},
      ).then((_) {
        if (mounted) {
          setState(() {
            imagesLoaded++;
          });
        }
      }).catchError((_) {
        if (mounted) {
          setState(() {
            imagesLoaded++;
          });
        }
      });

      futures.add(future);
    }

    await Future.wait(futures);
  }

  Future<void> generateStory() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
      isFavourite = false;
      loadingStage = 'story';
      imagesLoaded = 0;
      totalImages = 0;
    });

    try {
      if (geminiApiKey == 'PASTE_YOUR_GEMINI_API_KEY_HERE') {
        throw Exception('Add your Gemini API key in generated_stories.dart');
      }

      final isArabic = widget.languageCode == 'ar';

      final prompt = isArabic
          ? '''
أنشئ قصة أطفال بصيغة JSON صالحة فقط.

المتطلبات:
- الفئة العمرية: ${widget.age}
- الطول: ${widget.length}
- الموضوع: ${widget.theme}
- العنوان قصير وجذاب
- 3 صفحات بالضبط
- نص بسيط مناسب للأطفال (2-4 جمل قصيرة لكل صفحة)
- عنوان فرعي قصير
- رمز إيموجي واحد لكل صفحة
- imagePrompt: وصف مرئي قصير باللغة الإنجليزية فقط (5-8 كلمات)
- النصوص (title, subtitle, text) بالعربية
- imagePrompt بالإنجليزية فقط (مهم!)
- JSON فقط

{
  "title": "عنوان القصة",
  "subtitle": "عنوان فرعي قصير",
  "pages": [
    {"text": "نص الصفحة 1", "emoji": "🚀", "imagePrompt": "smiling little rocket flying through stars"},
    {"text": "نص الصفحة 2", "emoji": "🌟", "imagePrompt": "happy moon with friendly stars"},
    {"text": "نص الصفحة 3", "emoji": "🎉", "imagePrompt": "rocket landing in sunny field"}
  ]
}
'''
          : '''
Create a children story as valid JSON only.

Requirements:
- age group: ${widget.age}
- length: ${widget.length}
- theme: ${widget.theme}
- title short and attractive
- exactly 3 pages
- each page: 2 to 4 short child-friendly sentences
- short subtitle
- one emoji per page
- "imagePrompt" per page: 5-8 ENGLISH words describing the scene visually for a kids book illustration. Always in English.
- JSON only, no markdown.

{
  "title": "Story title",
  "subtitle": "Short subtitle",
  "pages": [
    {"text": "Page 1 text", "emoji": "🚀", "imagePrompt": "smiling little rocket flying through stars"},
    {"text": "Page 2 text", "emoji": "🌟", "imagePrompt": "happy moon with friendly stars"},
    {"text": "Page 3 text", "emoji": "🎉", "imagePrompt": "rocket landing in sunny field"}
  ]
}
''';

      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$geminiModel:generateContent?key=$geminiApiKey',
      );

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.9,
            'response_mime_type': 'application/json',
          }
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Gemini API error: ${response.body}');
      }

      final data = jsonDecode(response.body);
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

      if (text == null || text.toString().trim().isEmpty) {
        throw Exception('No story returned from Gemini');
      }

      final parsed = jsonDecode(text);
      final seedBase = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final pages = (parsed['pages'] as List<dynamic>)
          .asMap()
          .entries
          .map((entry) {
        final i = entry.key;
        final e = entry.value;
        final imagePrompt = (e['imagePrompt'] ?? e['text'] ?? '').toString();
        final imageUrl = buildImageUrl(imagePrompt, seed: seedBase + i);
        return StoryPageData(
          emoji: (e['emoji'] ?? '📖').toString(),
          text: (e['text'] ?? '').toString(),
          imagePrompt: imagePrompt,
          imageUrl: imageUrl,
        );
      }).toList();

      final builtStory = StoryResult(
        title: (parsed['title'] ?? 'Generated Story').toString(),
        subtitle: (parsed['subtitle'] ?? '').toString(),
        pages: pages,
      );

      setState(() {
        loadingStage = 'images';
        totalImages = pages.where((p) => p.imageUrl.isNotEmpty).length;
      });

      await _downloadAllImagesAndWait(pages);

      if (!mounted) return;
      setState(() {
        story = builtStory;
        isLoading = false;
        loadingStage = 'done';
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  void openStoryReader() {
    if (story == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StoryReaderPage(
          title: story!.title,
          subtitle: story!.subtitle,
          pages: story!.pages,
          languageCode: widget.languageCode,
        ),
      ),
    );
  }

  // ====== OPEN QR SHARE PAGE ======
  void openQrShare() {
    if (story == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QrSharePage(
          title: story!.title,
          subtitle: story!.subtitle,
          pages: story!.pages,
        ),
      ),
    );
  }

  Future<void> shareStory() async {
    if (story == null) return;

    final buffer = StringBuffer();
    buffer.writeln('📖 ${story!.title}');
    if (story!.subtitle.isNotEmpty) buffer.writeln(story!.subtitle);
    buffer.writeln('');
    buffer.writeln('👶 ${widget.age}  •  📏 ${widget.length}  •  🎨 ${widget.theme}');
    buffer.writeln('');
    buffer.writeln('─────────────────');
    buffer.writeln('');

    for (int i = 0; i < story!.pages.length; i++) {
      final page = story!.pages[i];
      buffer.writeln('${page.emoji}');
      buffer.writeln(page.text);
      buffer.writeln('');
    }

    buffer.writeln('─────────────────');
    buffer.writeln('✨ AI Story Generator for Kids');

    try {
      await Share.share(buffer.toString(), subject: story!.title);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share: $e')),
      );
    }
  }

  Future<void> addToFavourites() async {
    if (story == null || isSavingFavourite) return;

    setState(() {
      isSavingFavourite = true;
    });

    try {
      await UserDatabaseService().saveFavouriteStory(
        title: story!.title,
        subtitle: story!.subtitle,
        pages: story!.pages
            .map(
              (page) => {
                "emoji": page.emoji,
                "text": page.text,
                "imagePrompt": page.imagePrompt,
                "imageUrl": page.imageUrl,
              },
            )
            .toList(),
        ageGroup: widget.age,
        length: widget.length,
        theme: widget.theme,
        languageCode: widget.languageCode,
      );

      FavouriteStoriesStore.addStory(story!);

      setState(() {
        isFavourite = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'story_added'))),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save favourite: $e')),
      );
    }

    setState(() {
      isSavingFavourite = false;
    });
  }

  void goToCreateMoreStories() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const SelectionProfilePage()),
    );
  }

  void handleBottomNav(int index) {
    if (index == 0) {
      goToCreateMoreStories();
    } else if (index == 1) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => ChatPage()));
    } else if (index == 2) {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => const FavouriteStoryPage()));
    } else if (index == 4) {
      Navigator.push(context,
          MaterialPageRoute(builder: (context) => const AccountPage()));
    }
  }

  Widget buildHeroImage() {
    if (story == null || story!.pages.isEmpty) {
      return const Icon(Icons.auto_stories, size: 70, color: Colors.blue);
    }
    final firstUrl = story!.pages.first.imageUrl;
    if (firstUrl.isEmpty) {
      return const Icon(Icons.auto_stories, size: 70, color: Colors.blue);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: firstUrl,
        height: 130,
        width: 130,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (context, url) => Container(
          height: 130,
          width: 130,
          color: Colors.blue.shade50,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (context, url, error) =>
            const Icon(Icons.auto_stories, size: 70, color: Colors.blue),
      ),
    );
  }

  Widget buildPageThumb(StoryPageData page) {
    if (page.imageUrl.isEmpty) {
      return CircleAvatar(
        backgroundColor: const Color(0xffd9a3f7),
        child: Text(page.emoji, style: const TextStyle(fontSize: 20)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: page.imageUrl,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (context, url) => Container(
          width: 50,
          height: 50,
          color: Colors.blue.shade50,
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, url, error) => CircleAvatar(
          backgroundColor: const Color(0xffd9a3f7),
          child: Text(page.emoji, style: const TextStyle(fontSize: 20)),
        ),
      ),
    );
  }

  Widget buildLoadingScreen() {
    final isArabic = widget.languageCode == 'ar';

    String stageText;
    IconData stageIcon;
    double progress = 0;

    if (loadingStage == 'story') {
      stageText = isArabic ? 'جاري كتابة القصة...' : 'Writing the story...';
      stageIcon = Icons.edit_note;
      progress = 0.2;
    } else if (loadingStage == 'images') {
      stageText = isArabic
          ? 'جاري إنشاء الرسومات ($imagesLoaded / $totalImages)...'
          : 'Creating illustrations ($imagesLoaded / $totalImages)...';
      stageIcon = Icons.palette;
      progress = totalImages == 0
          ? 1.0
          : 0.3 + (0.7 * (imagesLoaded / totalImages));
    } else {
      stageText = isArabic ? 'تم!' : 'Done!';
      stageIcon = Icons.check_circle;
      progress = 1.0;
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(stageIcon, size: 60, color: Colors.blue),
            ),
            const SizedBox(height: 24),
            Text(
              isArabic ? 'إنشاء قصتك...' : 'Creating your story...',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              stageText,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: Colors.grey.shade300,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${(progress * 100).toInt()}%',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline,
                      color: Colors.orange, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'يستغرق إنشاء قصة فريدة مع الرسومات حوالي 30-60 ثانية'
                          : 'Creating a unique story with illustrations takes ~30-60 seconds',
                      style: TextStyle(
                          fontSize: 12, color: Colors.brown.shade700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildStoryContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 6),
              ],
            ),
            child: Column(
              children: [
                buildHeroImage(),
                const SizedBox(height: 10),
                Text(
                  story!.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  story!.subtitle,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 10),
                Text(
                  '${widget.age}  •  ${widget.length}  •  ${widget.theme}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: story!.pages.length,
            itemBuilder: (context, index) {
              final page = story!.pages[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: buildPageThumb(page),
                  title: Text('${index + 1}'),
                  subtitle: Text(
                    page.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing:
                      const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: openStoryReader,
                ),
              );
            },
          ),

          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: goToCreateMoreStories,
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'create_another_story')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink),
                  onPressed:
                      isSavingFavourite ? null : addToFavourites,
                  icon: Icon(isFavourite
                      ? Icons.favorite
                      : Icons.favorite_border),
                  label: Text(isSavingFavourite
                      ? tr(context, 'saving')
                      : tr(context, 'favourite')),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green),
                  onPressed: shareStory,
                  icon: const Icon(Icons.share),
                  label: Text(tr(context, 'share')),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue),
                  onPressed: openStoryReader,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(tr(context, 'read')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(tr(context, 'generated_story')),
        actions: [
          // ====== SHARE MENU (text or QR) ======
          PopupMenuButton<String>(
            icon: const Icon(Icons.share),
            enabled: story != null,
            onSelected: (value) {
              if (value == 'text') {
                shareStory();
              } else if (value == 'qr') {
                openQrShare();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'text',
                child: Row(
                  children: [
                    Icon(Icons.text_snippet, color: Colors.blue),
                    SizedBox(width: 10),
                    Text('Share as Text'),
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
            onPressed: story == null ? null : addToFavourites,
            icon: Icon(isFavourite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: isLoading
          ? buildLoadingScreen()
          : errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 60, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(errorMessage, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: generateStory,
                          child: Text(tr(context, 'try_again')),
                        ),
                      ],
                    ),
                  ),
                )
              : story == null
                  ? const Center(child: Text('No story'))
                  : buildStoryContent(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.black,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        onTap: handleBottomNav,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
        ],
      ),
    );
  }
}

class StoryResult {
  final String title;
  final String subtitle;
  final List<StoryPageData> pages;

  StoryResult({
    required this.title,
    required this.subtitle,
    required this.pages,
  });
}