import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OfflineStorageService {
  static final OfflineStorageService _instance =
      OfflineStorageService._internal();
  factory OfflineStorageService() => _instance;
  OfflineStorageService._internal();

  static const String _indexKey = 'offline_stories_index';

  // ====== GET STORAGE DIRECTORY ======
  Future<Directory> _getStoryDir(String storyId) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/offline_stories/$storyId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  // ====== DOWNLOAD ONE IMAGE TO LOCAL FILE ======
  Future<String?> _downloadImage(String url, String savePath) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 200) {
        final file = File(savePath);
        await file.writeAsBytes(response.bodyBytes);
        return savePath;
      }
    } catch (e) {
      debugPrint('Image download failed: $e');
    }
    return null;
  }

  // ====== SAVE STORY OFFLINE ======
  Future<bool> saveStoryOffline({
    required String storyId,
    required String title,
    required String subtitle,
    required List<Map<String, dynamic>> pages,
  }) async {
    try {
      final storyDir = await _getStoryDir(storyId);

      // Download all images
      final List<Map<String, dynamic>> localPages = [];
      for (int i = 0; i < pages.length; i++) {
        final page = pages[i];
        final imageUrl = (page['imageUrl'] ?? '').toString();

        String? localImagePath;
        if (imageUrl.isNotEmpty) {
          final imageFile = '${storyDir.path}/page_$i.jpg';
          localImagePath = await _downloadImage(imageUrl, imageFile);
        }

        localPages.add({
          'emoji': page['emoji'] ?? '📖',
          'text': page['text'] ?? '',
          'imagePrompt': page['imagePrompt'] ?? '',
          'imageUrl': imageUrl,
          'localImagePath': localImagePath ?? '',
        });
      }

      // Save story metadata as JSON
      final storyJson = {
        'id': storyId,
        'title': title,
        'subtitle': subtitle,
        'pages': localPages,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
      };

      final metaFile = File('${storyDir.path}/story.json');
      await metaFile.writeAsString(jsonEncode(storyJson));

      // Update index
      await _addToIndex(storyId);

      return true;
    } catch (e) {
      debugPrint('Save offline failed: $e');
      return false;
    }
  }

  // ====== ADD STORY ID TO INDEX ======
  Future<void> _addToIndex(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_indexKey) ?? [];
    if (!list.contains(storyId)) {
      list.add(storyId);
      await prefs.setStringList(_indexKey, list);
    }
  }

  // ====== REMOVE FROM INDEX ======
  Future<void> _removeFromIndex(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_indexKey) ?? [];
    list.remove(storyId);
    await prefs.setStringList(_indexKey, list);
  }

  // ====== CHECK IF STORY IS DOWNLOADED ======
  Future<bool> isStoryOffline(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_indexKey) ?? [];
    if (!list.contains(storyId)) return false;

    final docs = await getApplicationDocumentsDirectory();
    final metaFile = File('${docs.path}/offline_stories/$storyId/story.json');
    return await metaFile.exists();
  }

  // ====== LOAD ONE STORY FROM DISK ======
  Future<Map<String, dynamic>?> loadOfflineStory(String storyId) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final metaFile =
          File('${docs.path}/offline_stories/$storyId/story.json');
      if (!await metaFile.exists()) return null;

      final content = await metaFile.readAsString();
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Load offline story failed: $e');
      return null;
    }
  }

  // ====== LOAD ALL OFFLINE STORIES ======
  Future<List<Map<String, dynamic>>> loadAllOfflineStories() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_indexKey) ?? [];

    final List<Map<String, dynamic>> stories = [];
    for (final id in ids) {
      final story = await loadOfflineStory(id);
      if (story != null) {
        stories.add(story);
      }
    }
    return stories;
  }

  // ====== DELETE STORY FROM OFFLINE STORAGE ======
  Future<void> deleteOfflineStory(String storyId) async {
    try {
      final dir = await _getStoryDir(storyId);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      await _removeFromIndex(storyId);
    } catch (e) {
      debugPrint('Delete offline failed: $e');
    }
  }

  // ====== CLEAR ALL OFFLINE STORIES ======
  Future<void> clearAllOffline() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final root = Directory('${docs.path}/offline_stories');
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_indexKey);
    } catch (e) {
      debugPrint('Clear all failed: $e');
    }
  }

  // ====== STORAGE STATS ======
  Future<Map<String, dynamic>> getStorageStats() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_indexKey) ?? [];

    int totalBytes = 0;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final root = Directory('${docs.path}/offline_stories');
      if (await root.exists()) {
        await for (final entity in root.list(recursive: true)) {
          if (entity is File) {
            totalBytes += await entity.length();
          }
        }
      }
    } catch (_) {}

    return {
      'count': ids.length,
      'sizeBytes': totalBytes,
      'sizeReadable': _formatBytes(totalBytes),
    };
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}