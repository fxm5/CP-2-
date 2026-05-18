import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ChatMessage {
  final String role; // 'user' or 'model'
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.text,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class GeminiChatService {
  static const String _apiKey =
      'AIzaSyDCGNUcccyE4TG_j2M4fN2qWjJ3qwjSlww';
  static const String _model = 'gemini-2.5-flash-lite';

  // System instructions kept short to save tokens
  static String _systemInstruction(String langCode) {
    if (langCode == 'ar') {
      return '''
أنت "المساعد الذكي" داخل تطبيق AI Story Generator للأطفال.
- ردودك قصيرة ومناسبة للأطفال والآباء
- بالعربية الفصحى البسيطة
- التطبيق يولّد قصص أطفال بمساعدة الذكاء الاصطناعي مع رسومات وقراءة صوتية
- يدعم: إنشاء قصص (أعمار 3-5، 6-8، 9-10)، حفظ المفضلة، قراءة بدون إنترنت، الإشعارات، الرقابة الأبوية، المشاركة برمز QR
- إذا سُئلت عن شيء غير مناسب: ارفض بلطف
- لا تعطي معلومات طبية، مالية، أو قانونية
- اجعل الردود مفيدة وقصيرة (3-4 جمل عادةً)
''';
    }
    return '''
You are "AI Assistant" inside an AI Story Generator app for kids.
- Keep replies short, friendly, and family-safe
- The app generates kid-friendly stories using AI with illustrations and audio
- It supports: story generation (ages 3-5, 6-8, 9-10), themes Adventure/Education/Fairy tales, save favourites, offline reading, notifications, parental controls (PIN, content filter, screen time), QR sharing
- If asked something inappropriate or harmful, politely refuse
- No medical, financial, or legal advice
- Keep replies helpful and concise (3-4 sentences typically)
''';
  }

  Future<String> sendMessage({
    required List<ChatMessage> history,
    required String userMessage,
    required String languageCode,
  }) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    // Build conversation in Gemini's format
    final contents = <Map<String, dynamic>>[];

    // Include last 10 messages for context (keep payload small)
    final recentHistory = history.length > 10
        ? history.sublist(history.length - 10)
        : history;

    for (final m in recentHistory) {
      contents.add({
        'role': m.role,
        'parts': [
          {'text': m.text}
        ],
      });
    }

    // Add current user message
    contents.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ],
    });

    final body = {
      'system_instruction': {
        'parts': [
          {'text': _systemInstruction(languageCode)}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.8,
        'maxOutputTokens': 400,
      },
      'safetySettings': [
        {
          'category': 'HARM_CATEGORY_HARASSMENT',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE',
        },
        {
          'category': 'HARM_CATEGORY_HATE_SPEECH',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE',
        },
        {
          'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
          'threshold': 'BLOCK_LOW_AND_ABOVE',
        },
        {
          'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE',
        },
      ],
    };

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode != 200) {
        debugPrint('Gemini error ${response.statusCode}: ${response.body}');
        throw Exception('API ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('No reply');
      }

      final parts = candidates[0]['content']?['parts'] as List?;
      if (parts == null || parts.isEmpty) {
        // Could be safety-blocked
        final finishReason = candidates[0]['finishReason'];
        if (finishReason == 'SAFETY') {
          return languageCode == 'ar'
              ? 'عذراً، لا أستطيع الإجابة على هذا. هل تريد أن نتحدث عن شيء آخر؟ 😊'
              : "Sorry, I can't answer that. Want to talk about something else? 😊";
        }
        throw Exception('Empty reply');
      }

      final text = (parts[0]['text'] ?? '').toString().trim();
      return text.isEmpty
          ? (languageCode == 'ar'
              ? 'لم أفهم. هل يمكنك إعادة الصياغة؟'
              : "I didn't catch that. Can you rephrase?")
          : text;
    } catch (e) {
      debugPrint('Gemini chat error: $e');
      rethrow;
    }
  }
}