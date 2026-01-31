import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../admob/adsmanager.dart';
import '../../src/constant.dart';
import 'theme.dart';
import 'components/studio_scaffold.dart';

class OnboardingChatScreen extends StatefulWidget {
  final VoidCallback? onFinish;
  const OnboardingChatScreen({super.key, this.onFinish});

  @override
  State<OnboardingChatScreen> createState() => _OnboardingChatScreenState();
}

class _ChatMessage {
  final String role;
  final String text;
  _ChatMessage(this.role, this.text);
}

class _OnboardingChatScreenState extends State<OnboardingChatScreen> {
  final List<_ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  // State
  int _step = 0;
  bool _isTyping = false;
  String _typingText = "";
  int? _selectedChoiceIndex;
  Timer? _typingTimer;

  // Questions (Keeping content similar but slightly generic for Studio vibe)
  final List<Map<String, dynamic>> _questions = [
    {
      'q': '✨ Welcome to Midjourney Studio!\n\nWhat kind of art do you want to create?',
      'choices': ['Realistic Photos', 'Digital Art', 'Anime/Manga', 'Abstract'],
    },
    {
      'q': 'How will you start your creation?',
      'choices': ['Upload Photo', 'Use Camera', 'Text Prompt Only'],
    },
    {
      'q': 'Pick a default aspect ratio:',
      'choices': ['9:16 (Story)', '3:4 (Portrait)', '1:1 (Square)'],
    },
    {
      'q': 'Ready to unlock full creative power?',
      'choices': ['Show Premium', 'Start Free'],
    },
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      _botSpeak(_questions[0]['q']);
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    super.dispose();
  }

  void _botSpeak(String text) {
    setState(() {
      _isTyping = true;
      _typingText = "";
      _selectedChoiceIndex = null;
    });

    int i = 0;
    _typingTimer?.cancel();
    _typingTimer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
      if (i < text.length) {
        setState(() => _typingText += text[i]);
        i++;
        _scrollToBottom();
      } else {
        timer.cancel();
        setState(() {
          _isTyping = false;
          _messages.add(_ChatMessage('bot', text));
        });
        _scrollToBottom();
      }
    });
  }

  void _userRespond(int index, String text) async {
    if (_isTyping) return;

    setState(() {
      _selectedChoiceIndex = index;
      _messages.add(_ChatMessage('user', text));
    });
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 600));

    // Next step or finish
    if (_step < _questions.length - 1) {
      _step++;
      _botSpeak(_questions[_step]['q']);

      // Monetization hook similar to old app
      if (_step % 2 == 0) {
        try {
          AdMobManager().showInterstitialAd();
        } catch (_) {}
      }
    } else {
       // Last step logic
       if (text.contains("Premium")) {
         await presentPaywall();
       }
       _finish();
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    widget.onFinish?.call();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentQ = _questions[_step];

    return StudioScaffold(
      appBar: AppBar(
        title: Text(
          "Welcome",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold, color: AppTheme.textPrimary
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _Bubble(isBot: true, text: _typingText.isEmpty ? "..." : _typingText);
                }
                final msg = _messages[index];
                return _Bubble(isBot: msg.role == 'bot', text: msg.text);
              },
            ),
          ),

          // Choices
          if (!_isTyping && _selectedChoiceIndex == null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.end,
                  children: List.generate(
                    (currentQ['choices'] as List).length,
                    (i) => ActionChip(
                      label: Text(currentQ['choices'][i]),
                      backgroundColor: AppTheme.accent.withOpacity(0.1),
                      side: BorderSide(color: AppTheme.accent.withOpacity(0.3)),
                      labelStyle: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
                      onPressed: () => _userRespond(i, currentQ['choices'][i]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool isBot;
  final String text;

  const _Bubble({required this.isBot, required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isBot ? AppTheme.surface : AppTheme.accent.withOpacity(0.2),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isBot ? 4 : 16),
            bottomRight: Radius.circular(isBot ? 16 : 4),
          ),
          border: Border.all(
            color: isBot ? Colors.white10 : AppTheme.accent.withOpacity(0.3),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, height: 1.4),
        ),
      ),
    );
  }
}
