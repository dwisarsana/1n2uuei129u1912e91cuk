// onboard_toys.dart — Onboarding (Cupertino-first) for AI Car Owner — Neon
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors, CircleAvatar; // only Colors, CircleAvatar
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admob/adsmanager.dart';
import '../src/constant.dart'; // presentPaywall(), AdMobManager

// ============== Helpers ==============
String safeString(String input) {
  return input.replaceAll(RegExp(
      r'([^\u0000-\uD7FF\uE000-\uFFFF]|[\uD800-\uDBFF](?![\uDC00-\uDFFF])|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF])'), '');
}

class ChatMessage {
  final String role; // 'bot' or 'user'
  final String text;
  ChatMessage({required this.role, required this.text});
}

class OnboardingChatScreen extends StatefulWidget {
  final VoidCallback? onFinish;
  const OnboardingChatScreen({Key? key, this.onFinish}) : super(key: key);

  @override
  State<OnboardingChatScreen> createState() => _OnboardingChatScreenState();
}

enum OnboardStatus { showQuestion, typingExplain, waitUser }

class _OnboardingChatScreenState extends State<OnboardingChatScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  int _step = 0;

  String _typingText = "";
  bool _isTyping = false;
  Timer? _typingTimer;
  int? _selectedChoice;
  OnboardStatus _status = OnboardStatus.showQuestion;

  // ===== Neon palette (match Toys/History) =====
  static const _bg = Color(0xFF0A0E14);
  static const _panel = Color(0xFF121826);
  static const _accent = Color(0xFF00E7F2); // cyan
  static const _secondary = Color(0xFF8A5CF6); // violet
  static const _textLight = CupertinoColors.white;

  // Monetization toggle (alternate: AdMob ↔ Paywall)
  bool _toggleMonetize = false; // false = Ad first, true = Paywall
  int _botTurns = 0;

  // ============== Onboarding Questions (AI Car Owner) ==============
  final List<Map<String, dynamic>> _questions = [
    {
      'q':
      '🚗 Welcome to **AI Supercar Photo Realistic**!\n\nPick your starting vibe:',
      'choices': [
        'Street Racing Japan',
        'Clean Tuner Meet',
        'Luxury Night City',
        'Neon Rain Noir',
      ],
      'explain': [
        'Great! Expect blue/cyan neon, wet asphalt reflections, and dramatic angles.',
        'Nice! Crisp lighting, parking-deck skyline glow, and tidy stance.',
        'Classy! Glossy highlights, premium locations, and subtle rim lights.',
        'Moody! Rain streaks, bokeh signage, and high-contrast neon bloom.',
      ],
    },
    {
      'q': 'Where will your starting image come from?',
      'choices': [
        'Gallery',
        'Camera',
        'Use sample later',
        'I will pick after',
      ],
      'explain': [
        'Perfect—pick an image from your gallery anytime on the main screen.',
        'Great—capture a shot and we’ll transform it into a neon car portrait.',
        'No problem—try styles first, then use a sample to preview.',
        'Okay—choose a style now; you can add your photo later.',
      ],
    },
    {
      'q': 'Choose your scene:',
      'choices': [
        'McD parking lot',
        'Rooftop parking',
        'Neon carwash',
        'Tunnel exit',
      ],
      'explain': [
        'McD lot signage, sodium lights, wet reflections — iconic night vibe.',
        'Skyline glow, safety rails, and numbered bays — cinematic and clean.',
        'LED arches, mist, glossy surfaces — loud neon energy.',
        'Specular tiles, steam, and bold perspective lines — dramatic.',
      ],
    },
    {
      'q': 'Add extras to your look?',
      'choices': [
        'License plate overlay',
        'Neon underglow',
        'Cinematic crop 9:16',
        'Surprise me',
      ],
      'explain': [
        'Done! We’ll overlay a localized plate on the front/rear.',
        'Awesome — a subtle cyan/violet underglow will be added.',
        'Locked — portrait-friendly vertical crop with balanced composition.',
        'Fun! We’ll pick tasteful extras that fit your vibe.',
      ],
    },
    {
      'q': 'Ready to unlock full quality & styles?',
      'choices': [
        'Yes, show Premium',
        'Let’s start free mode',
      ],
      'explain': [
        'Premium unlocks **high quality, faster queue, and all styles**.',
        'Great—try free mode now, you can upgrade anytime.',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), () {
      _showBotQuestion(_questions[0]['q'] as String);
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    super.dispose();
  }

  // ===== Monetization hook (alternate every bot message) =====
  Future<void> _monetizeAfterBotMessage() async {
    _botTurns++;
    _toggleMonetize = !_toggleMonetize;
    try {
      if (_toggleMonetize) {
        await presentPaywall();
      } else {
        AdMobManager().showInterstitialAd();
      }
    } catch (_) {
      // silent catch: if SDK not ready, continue onboarding
    }
  }

  // ============== Bot typing logic ==============
  void _showBotQuestion(String text) {
    _typingTimer?.cancel();
    setState(() {
      _isTyping = true;
      _typingText = "";
      _status = OnboardStatus.showQuestion;
      _selectedChoice = null;
    });
    int i = 0;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 12), (timer) {
      if (i < text.length) {
        _typingText += text[i];
        i++;
        _scrollToBottom();
      } else {
        timer.cancel();
        setState(() {
          _messages.add(ChatMessage(role: 'bot', text: text));
          _isTyping = false;
          _typingText = "";
          _status = OnboardStatus.waitUser;
        });
        _scrollToBottom();
        _monetizeAfterBotMessage();
      }
    });
  }

  void _showBotExplain(String text) {
    _typingTimer?.cancel();
    setState(() {
      _isTyping = true;
      _typingText = "";
      _status = OnboardStatus.typingExplain;
    });
    int i = 0;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 12), (timer) {
      if (i < text.length) {
        _typingText += text[i];
        i++;
        _scrollToBottom();
      } else {
        timer.cancel();
        setState(() {
          _messages.add(ChatMessage(role: 'bot', text: text));
          _isTyping = false;
          _typingText = "";
        });
        _scrollToBottom();
        _monetizeAfterBotMessage();
        Future.delayed(const Duration(milliseconds: 320), () {
          if (_step < _questions.length - 1) {
            setState(() => _step++);
            _showBotQuestion(_questions[_step]['q'] as String);
          } else {
            _onFinishOnboarding();
          }
        });
      }
    });
  }

  Future<void> _onSelectChoice(int idx) async {
    if (_isTyping || _selectedChoice != null || _status != OnboardStatus.waitUser) return;

    setState(() {
      _selectedChoice = idx;
      _messages.add(ChatMessage(
        role: 'user',
        text: _questions[_step]['choices'][idx] as String,
      ));
      _status = OnboardStatus.typingExplain;
    });

    await Future.delayed(const Duration(milliseconds: 280));
    _showBotExplain(_questions[_step]['explain'][idx] as String);
  }

  Future<void> _onFinishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    await Future.delayed(const Duration(milliseconds: 520));
    widget.onFinish?.call();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ============== UI bits ==============
  Widget _avatar({required bool isBot}) {
    final icon = isBot ? CupertinoIcons.bolt_fill : CupertinoIcons.car_fill;
    final bg = isBot ? _secondary.withOpacity(.22) : _accent.withOpacity(.22);
    return CircleAvatar(
      radius: 18,
      backgroundColor: bg,
      child: Icon(icon, color: _textLight, size: 18),
    );
  }

  BoxDecoration _bubbleDeco(bool isBot) {
    final colors = isBot
        ? [const Color(0xFF1C2030), const Color(0xFF1A1F2D)]
        : [const Color(0xFF0F1C22), const Color(0xFF13232C)];
    final glow = isBot ? _secondary : _accent;
    return BoxDecoration(
      gradient: LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: glow.withOpacity(.30), width: 1),
      boxShadow: [
        BoxShadow(color: glow.withOpacity(.20), blurRadius: 14, offset: const Offset(0, 6)),
      ],
    );
  }

  Widget _bubble({required bool isBot, required Widget child}) {
    return Container(
      margin: EdgeInsets.only(
        bottom: 12,
        left: isBot ? 0 : 40,
        right: isBot ? 40 : 0,
      ),
      alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        decoration: _bubbleDeco(isBot),
        child: child,
      ),
    );
  }

  Widget _typingBubble() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _avatar(isBot: true),
        const SizedBox(width: 8),
        Flexible(
          child: _bubble(
            isBot: true,
            child: Text(
              _typingText.isEmpty ? '…' : _typingText,
              style: GoogleFonts.poppins(
                color: _textLight.withOpacity(0.9),
                fontWeight: FontWeight.w600,
                fontSize: 15,
                letterSpacing: .2,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _choiceButton(String label, bool selected, VoidCallback? onPressed) {
    final gradient = LinearGradient(
      colors: selected
          ? [_accent, _secondary]
          : [const Color(0xFF1A2130), const Color(0xFF151B27)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    final border = Border.all(color: (selected ? _accent : Colors.white).withOpacity(.18));

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        border: border,
        boxShadow: selected
            ? [
          BoxShadow(color: _accent.withOpacity(.25), blurRadius: 18, offset: const Offset(0, 8)),
        ]
            : const [],
      ),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        onPressed: onPressed,
        child: Text(
          safeString(label),
          style: GoogleFonts.poppins(
            color: _textLight,
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final renderMessages = List<ChatMessage>.of(_messages);
    final currentQ = (_step < _questions.length) ? _questions[_step] : null;

    return CupertinoPageScaffold(
      backgroundColor: _bg,
      navigationBar: CupertinoNavigationBar(
        middle: ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [_accent, _secondary],
          ).createShader(r),
          child: Text(
            'AI Supercar Photo Realistic',
            style: GoogleFonts.poppins(
              color: _textLight,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              letterSpacing: .2,
              decoration: TextDecoration.none,
            ),
          ),
        ),
        border: null,
        backgroundColor: _bg.withOpacity(.92),
      ),
      child: Stack(
        children: [
          const _NeonBackdrop(),
          SafeArea(
            bottom: true,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Text(
                  'Let\'s set up your neon car studio',
                  style: GoogleFonts.poppins(
                    color: _textLight.withOpacity(.85),
                    fontWeight: FontWeight.w600,
                    fontSize: 14.8,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 12),
                // Messages
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    itemCount: renderMessages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (_isTyping && i == renderMessages.length) {
                        return _typingBubble();
                      }
                      final m = renderMessages[i];
                      final isBot = m.role == 'bot';
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (isBot) ...[
                            _avatar(isBot: true),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: _bubble(
                              isBot: isBot,
                              child: Text(
                                safeString(m.text),
                                style: GoogleFonts.poppins(
                                  color: _textLight,
                                  fontWeight: isBot ? FontWeight.w500 : FontWeight.w800,
                                  fontSize: 15,
                                  height: 1.35,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                          if (!isBot) ...[
                            const SizedBox(width: 8),
                            _avatar(isBot: false),
                          ]
                        ],
                      );
                    },
                  ),
                ),
                // Choices
                if (currentQ != null && !_isTyping && _status == OnboardStatus.waitUser)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28.0, left: 8, right: 8),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: List<Widget>.generate(
                        (currentQ['choices'] as List).length,
                            (idx) => _choiceButton(
                          currentQ['choices'][idx] as String,
                          _selectedChoice == idx,
                          (_isTyping || _selectedChoice != null) ? null : () => _onSelectChoice(idx),
                        ),
                      ),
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

// ===== Neon Backdrop (soft glow) =====
class _NeonBackdrop extends StatelessWidget {
  const _NeonBackdrop();
  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(
        painter: _NeonPainter(),
      ),
    );
  }
}

class _NeonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final g1 = RadialGradient(
      colors: [
        _OnboardingChatScreenState._secondary.withOpacity(.18),
        Colors.transparent,
      ],
      radius: 0.75,
      center: const Alignment(-.85, -.9),
    ).createShader(rect);

    final g2 = RadialGradient(
      colors: [
        _OnboardingChatScreenState._accent.withOpacity(.16),
        Colors.transparent,
      ],
      radius: 0.85,
      center: const Alignment(.9, .85),
    ).createShader(rect);

    final p = Paint()..blendMode = BlendMode.plus;
    p.shader = g1;
    canvas.drawRect(rect, p);
    p.shader = g2;
    canvas.drawRect(rect, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
