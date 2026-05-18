import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_localizations.dart';
import 'gemini_chat_service.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final GeminiChatService _ai = GeminiChatService();

  final List<ChatMessage> messages = [];
  bool isTyping = false;
  bool isOnline = true;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _addGreeting();
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    setState(() {
      isOnline = !result.contains(ConnectivityResult.none);
    });
  }

  void _addGreeting() {
    // Delayed so context is available
    Future.microtask(() {
      if (!mounted) return;
      setState(() {
        messages.add(ChatMessage(
          role: 'model',
          text: tr(context, 'chat_greeting'),
        ));
      });
    });
  }

  Future<void> sendMessage([String? quickMessage]) async {
    final userText = (quickMessage ?? messageController.text).trim();
    if (userText.isEmpty || isTyping) return;

    messageController.clear();

    setState(() {
      messages.add(ChatMessage(role: 'user', text: userText));
      isTyping = true;
    });
    _scrollToBottom();

    await _checkConnectivity();

    final appLang = AppLanguageProvider.of(context);
    final langCode = appLang?.locale.languageCode ?? 'en';

    String reply;

    if (isOnline) {
      try {
        reply = await _ai.sendMessage(
          history: messages.where((m) => m != messages.last).toList(),
          userMessage: userText,
          languageCode: langCode,
        );
      } catch (e) {
        // Fall back to keyword bot if AI fails
        reply = _keywordFallback(userText, langCode);
      }
    } else {
      // Offline → keyword bot + notice
      reply = _keywordFallback(userText, langCode);
    }

    if (!mounted) return;
    setState(() {
      messages.add(ChatMessage(role: 'model', text: reply));
      isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent + 100,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // ====== OFFLINE FALLBACK (your original keyword bot) ======
  String _keywordFallback(String message, String lang) {
    final msg = message.toLowerCase();
    final isAr = lang == 'ar';

    bool has(List<String> kws) {
      for (final k in kws) {
        if (msg.contains(k)) return true;
      }
      return false;
    }

    if (has(['hello', 'hi', 'hey', 'salam', 'مرحبا', 'اهلا', 'هلا'])) {
      return isAr
          ? 'مرحباً 😊 كيف يمكنني مساعدتك؟'
          : 'Hello 😊 How can I help you today?';
    }

    if (has(['story', 'قصة', 'قصص'])) {
      return isAr
          ? 'لإنشاء قصة: افتح صفحة الاختيار، اختر العمر والطول والموضوع، ثم اضغط "إنشاء قصة".'
          : 'To create a story: open the Selection page, pick age, length, and theme, then tap "Generate Story".';
    }

    if (has(['favourite', 'favorite', 'مفضلة', 'محفوظة'])) {
      return isAr
          ? 'يمكنك حفظ القصص في المفضلة بالضغط على أيقونة القلب.'
          : 'You can save stories to favourites by tapping the heart icon.';
    }

    if (has(['help', 'مساعدة'])) {
      return isAr
          ? '''يمكنني مساعدتك في:
- إنشاء القصص
- القراءة الصوتية
- حفظ المفضلة
- الإشعارات
- الإعدادات'''
          : '''I can help with:
- Story creation
- Audio reading
- Favourites
- Notifications
- Settings''';
    }

    return isAr
        ? 'لم أفهم تماماً. جرّب: قصة، مفضلة، إعدادات، مساعدة.'
        : "I didn't quite understand. Try: story, favourite, settings, help.";
  }

  void _copyMessage(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, 'message_copied')),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _clearChat() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(context, 'clear_chat')),
        content: Text(tr(context, 'clear_chat_confirm')),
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
      setState(() {
        messages.clear();
      });
      _addGreeting();
    }
  }

  Widget bubble(ChatMessage msg) {
    final isUser = msg.role == 'user';
    return GestureDetector(
      onLongPress: () => _copyMessage(msg.text),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            gradient: isUser
                ? const LinearGradient(
                    colors: [Color(0xff4a90e2), Color(0xff357abd)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isUser ? null : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        size: 12,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AI',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple.shade700,
                      ),
                    ),
                  ],
                ),
              if (!isUser) const SizedBox(height: 4),
              Text(
                msg.text,
                style: TextStyle(
                  color: isUser ? Colors.white : Colors.black87,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget typingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            _DotPulse(delay: 0),
            SizedBox(width: 4),
            _DotPulse(delay: 200),
            SizedBox(width: 4),
            _DotPulse(delay: 400),
          ],
        ),
      ),
    );
  }

  Widget quickButton(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: const Icon(Icons.auto_awesome, size: 14, color: Colors.purple),
        label: Text(text, style: const TextStyle(fontSize: 12)),
        onPressed: () => sendMessage(text),
        backgroundColor: Colors.purple.shade50,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr(context, 'ai_assistant')),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isOnline ? Colors.greenAccent : Colors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isOnline
                      ? tr(context, 'ai_powered_by')
                      : tr(context, 'offline'),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: tr(context, 'clear_chat'),
            onPressed: _clearChat,
          ),
        ],
      ),
      body: Column(
        children: [
          // Connection banner
          if (!isOnline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              color: Colors.orange.shade100,
              child: Row(
                children: [
                  const Icon(Icons.wifi_off, color: Colors.orange, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(context, 'ai_offline_msg'),
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // Quick suggestion chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                quickButton(tr(context, 'suggest_1')),
                quickButton(tr(context, 'suggest_2')),
                quickButton(tr(context, 'suggest_3')),
                quickButton(tr(context, 'suggest_4')),
              ],
            ),
          ),

          // Message list
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length + (isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == messages.length) {
                  return typingBubble();
                }
                return bubble(messages[index]);
              },
            ),
          ),

          // Input area
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    onSubmitted: (_) => sendMessage(),
                    textInputAction: TextInputAction.send,
                    enabled: !isTyping,
                    decoration: InputDecoration(
                      hintText: tr(context, 'type_message'),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xff4a90e2), Color(0xff357abd)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      isTyping ? Icons.hourglass_empty : Icons.send,
                      color: Colors.white,
                    ),
                    onPressed: isTyping ? null : () => sendMessage(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ====== ANIMATED DOT FOR TYPING INDICATOR ======
class _DotPulse extends StatefulWidget {
  final int delay;
  const _DotPulse({required this.delay});

  @override
  State<_DotPulse> createState() => _DotPulseState();
}

class _DotPulseState extends State<_DotPulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: Colors.purple.shade400,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}