// lib/ui/ai_car_owner/toys_screen.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:animate_do/animate_do.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:page_transition/page_transition.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../apikey/api.dart';
import '../fullscreen.dart';
import '../src/constant.dart';
import 'History.dart';
import 'more.dart';

class ToysScreen extends StatefulWidget {
  const ToysScreen({super.key});
  @override
  State<ToysScreen> createState() => _ToysScreenState();
}

class _ToysScreenState extends State<ToysScreen> with TickerProviderStateMixin {
  // --- services ---
  final _picker = ImagePicker();
  final _service = ReplicateNanoBananaService();

  // --- image / result ---
  Uint8List? _pickedBytes;
  double? _aspectRatio;
  String? _outputUrl;

  // --- UI state ---
  bool _busy = false;
  bool _advanceMode = false;

  // --- prompts & paging (4 per page) ---
  List<Map<String, dynamic>> _prompts = [];
  List<List<Map<String, dynamic>>> _pagesOf4 = [];
  int _currentPage = 0;
  final _pageCtrl = PageController(viewportFraction: 1.0);

  // --- selection / custom prompt ---
  int? _selectedId;
  String? _selectedText;
  final _controller = TextEditingController();

  // --- history (shared prefs) ---
  static const _historyKey = 'ai_toys_history_v1';
  List<_HistoryItem> _history = [];

  // --- history carousel (auto-scroll) ---
  final _historyCtrl = PageController(viewportFraction: 0.78);
  Timer? _historyTimer;
  int _historyIndex = 0;
  String _targetRatio = "9:16"; // visual guidance only
  bool _showGuide = true;

  @override
  void initState() {
    super.initState();
    _loadPrompts();
    _loadHistory();
    _startHistoryAutoScroll();
  }

  @override
  void dispose() {
    _historyTimer?.cancel();
    _historyCtrl.dispose();
    _pageCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }
  void _clearImage() {
    setState(() {
      _pickedBytes = null;
      _aspectRatio = null;
      _outputUrl = null;
    });
    HapticFeedback.lightImpact();
  }
  // ========= data load =========
  Future<void> _loadPrompts() async {
    final raw = await rootBundle.loadString("assets/prompt.json");
    final j = jsonDecode(raw);
    final list = (j["prompts"] as List)
        .map<Map<String, dynamic>>((e) => {"id": e["id"], "text": e["text"]})
        .toList();

    final pages = <List<Map<String, dynamic>>>[];
    for (int i = 0; i < list.length; i += 4) {
      pages.add(list.sublist(i, (i + 4).clamp(0, list.length)));
    }

    setState(() {
      _prompts = list;
      _pagesOf4 = pages;
    });
  }
  void _openSettingsMenu() {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text(
          "Menu",
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
              ReviewAppGlobal();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(CupertinoIcons.rectangle_fill_on_rectangle_angled_fill),
                SizedBox(width: 8),
                Text("History"),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MoreCameraProPage()),
              );
              Bintang();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(CupertinoIcons.gear_alt_fill),
                SizedBox(width: 8),
                Text("More / Settings"),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ),
    );
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    final list = <_HistoryItem>[];
    for (final s in raw) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        list.add(_HistoryItem.fromJson(m));
      } catch (_) {}
    }
    setState(() => _history = list);
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _history.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_historyKey, encoded);
  }

  Future<void> _addToHistory({
    required String url,
    required String prompt,
    required Uint8List inputBytes,
  }) async {
    final item = _HistoryItem(
      url: url,
      prompt: prompt,
      inputBase64: base64Encode(inputBytes),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    setState(() {
      _history.insert(0, item);
      if (_history.length > 20) {
        _history = _history.sublist(0, 20);
      }
    });
    await _saveHistory();
  }

  // ========= image pick =========
  Future<void> _pickImage(ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 95);
    if (x == null) return;
    final bytes = await x.readAsBytes();

    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final w = frame.image.width.toDouble();
    final h = frame.image.height.toDouble();

    setState(() {
      _pickedBytes = bytes;
      _aspectRatio = w / h;
    });
    ReviewAppGlobal();
  }

  // ========= premium gate =========
  Future<bool> _ensurePremium() async {
    if (await checkPremium()) return true;

    final upgraded = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'premium',
      barrierColor: Colors.black87.withOpacity(0.85),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, __, ___) {
        return PremiumAdPopup(
          onPurchase: () async {
            final ok = await presentPaywall();              // <— now returns robust result
            if (context.mounted) Navigator.of(context).pop(ok);
          },
          onClose: () => Navigator.of(context).pop(false),
        );
      },
    );

    // If dialog reported success, great. Else, one last fresh check.
    if (upgraded == true) return true;
    return await checkPremiumFresh();
  }


  // ========= generate flow (NEW) =========
  Future<void> _preflightAndGenerate() async {
    final ok = await _showPreflightSheet();
    if (ok != true) return;

    final canProceed = await _ensurePremium();
    if (!canProceed) {
      _snack("🔒 Premium is required to generate high-quality results.");
      return;
    }

    await _generate();
  }

  Future<void> _generate() async {
    if (_pickedBytes == null) {
      _snack("⚠️ Please select or capture an image first");
      return;
    }
    final prompt = _advanceMode ? _controller.text.trim() : (_selectedText ?? "");
    if (prompt.isEmpty) {
      _snack("⚠️ Please choose a style or write a prompt");
      return;
    }

    if (!mounted) return;
    setState(() {
      _busy = true;
      _outputUrl = null;
    });

    final url = await _service.generate(bytes: _pickedBytes!, prompt: prompt);

    if (!mounted) return;
    setState(() {
      _outputUrl = url;
      _busy = false;
    });

    if (url == null) {
      _snack("❌ Failed to generate result");
    } else {
      await _addToHistory(url: url, prompt: prompt, inputBytes: _pickedBytes!);
      _openResultShowcase(outputUrl: url, prompt: prompt, beforeBytes: _pickedBytes!);
    }
  }

  // ========= helpers =========
  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  bool get _hasPromptSelection {
    if (_advanceMode) return _controller.text.trim().isNotEmpty;
    return _selectedText != null;
  }

  // ======== TITLE from JSON ========
  String _titleFromPrompt(String p) {
    final moodMatch = RegExp(r'Style\s*&\s*Mood:\s*([^\.\n]+)').firstMatch(p);
    final vehicleMatch = RegExp(r'Vehicle\s*\((?:Sports Car|Motorcycle|Sports Cars)\):\s*([^\.\n]+)').firstMatch(p);
    String mood = moodMatch?.group(1)?.trim() ?? '';
    String vehicleRaw = vehicleMatch?.group(1)?.trim() ?? '';
    String vehicle = vehicleRaw.isEmpty ? '' : vehicleRaw.split(',').first.trim();
    if (mood.isEmpty && vehicle.isEmpty) return "Car Portrait";
    if (mood.isNotEmpty && vehicle.isNotEmpty) return "$mood • $vehicle";
    return mood.isNotEmpty ? mood : vehicle;
  }

  IconData _iconForPrompt(String p) {
    final s = p.toLowerCase();
    if (s.contains("neon") || s.contains("cyber")) return CupertinoIcons.bolt_fill;
    if (s.contains("drift") || s.contains("racing")) return Icons.flag_rounded;
    if (s.contains("luxury") || s.contains("elegant")) return Icons.diamond_rounded;
    if (s.contains("retro") || s.contains("90s")) return Icons.timelapse;
    if (s.contains("rain") || s.contains("fog")) return CupertinoIcons.cloud_rain;
    if (s.contains("motorcycle")) return Icons.two_wheeler_rounded;
    return Icons.directions_car_filled_rounded;
  }

  // ========= history carousel auto =========
  void _startHistoryAutoScroll() {
    _historyTimer?.cancel();
    _historyTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _history.isEmpty) return;
      _historyIndex = (_historyIndex + 1) % _history.length;
      _historyCtrl.animateToPage(
        _historyIndex,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );
    });
  }

  // ========= UI =========
  @override
  Widget build(BuildContext context) {
    final canGenerate = _hasPromptSelection && !_busy;

    return Scaffold(
      backgroundColor: _Neon.bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [_Neon.accent, _Neon.secondary],
          ).createShader(r),
          child: const Text(
            "AI Supercar ⚡️",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: .4,
              color: Colors.white,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(CupertinoIcons.settings),
            onPressed: _openSettingsMenu, // <= satu tombol saja
          ),
          const SizedBox(width: 6),
        ],
      ),

      body: Stack(
        children: [
          const _NeonBackdrop(),
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate.fixed([
                    _headerMeter(),
                    const SizedBox(height: 14),
                    _inputSection(),
                    const SizedBox(height: 14),
                    _modeToggle(),
                    const SizedBox(height: 10),
                    if (!_advanceMode) _stylesPager() else _advanceEditor(),
                    const SizedBox(height: 18),
                    _historyCarousel(),
                    const SizedBox(height: 120), // space for Neon Dock
                  ]),
                ),
              ),
            ],
          ),

          // Sticky Neon Dock (CTA)
          _neonDock(
            canGenerate: canGenerate,
            onPressed: canGenerate ? _preflightAndGenerate : null,
          ),

          if (_busy) _loadingOverlay(),
        ],
      ),
    );
  }

  // ======= Header =======
  Widget _headerMeter() {
    return FadeInDown(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _Neon.glass(),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [_Neon.accent, _Neon.secondary]),
                boxShadow: [BoxShadow(color: _Neon.accent.withOpacity(.35), blurRadius: 16, spreadRadius: 1)],
              ),
              child: const Icon(Icons.directions_car_filled_rounded, color: Colors.black),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Neon Garage — Pick a photo, choose a style, then generate a 9:16 car portrait.',
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 10),
            _neonChip('9:16'),
          ],
        ),
      ),
    );
  }


  // ======= Input (NEON) =======
  Widget _inputSection() {
    final hasImage = _pickedBytes != null;
    final liveAspect = _aspectRatio ?? (9 / 16); // default preview portrait
    final ratioMap = {"9:16": 9 / 16, "3:4": 3 / 4, "1:1": 1.0};
    final guideAspect = ratioMap[_targetRatio] ?? (9 / 16);

    return ElasticIn(
      child: Container(
        decoration: _Neon.glass(),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.camera_viewfinder, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Text("Input Image",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  if (hasImage)
                    _miniButton(
                      icon: CupertinoIcons.delete_left,
                      label: "Clear",
                      color: const Color(0xFFFF6B6B),
                      onTap: _clearImage,
                    ),
                ],
              ),
            ),

            // Preview + overlay
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.passthrough,
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: liveAspect,
                      child: hasImage
                          ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
                          : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withOpacity(.03),
                              Colors.white.withOpacity(.015),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: Icon(CupertinoIcons.photo, color: Colors.white30, size: 30),
                        ),
                      ),
                    ),

                    if (_showGuide)
                      Center(
                        child: AspectRatio(
                          aspectRatio: guideAspect,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _Neon.accent.withOpacity(.9), width: 1.6),
                              boxShadow: [
                                BoxShadow(
                                  color: _Neon.accent.withOpacity(.28),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // FAB mini
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Row(
                        children: [
                          _fabMini(
                            icon: CupertinoIcons.photo_on_rectangle,
                            onTap: () => _pickImage(ImageSource.gallery),
                          ),
                          const SizedBox(width: 8),
                          _fabMini(
                            icon: CupertinoIcons.camera_fill,
                            onTap: () => _pickImage(ImageSource.camera),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Toolbar bawah: ratio + guide toggle
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  _ratioPill("9:16"),
                  const SizedBox(width: 6),
                  _ratioPill("3:4"),
                  const SizedBox(width: 6),
                  _ratioPill("1:1"),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _showGuide = !_showGuide),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white.withOpacity(.06),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _showGuide ? CupertinoIcons.square_on_square : CupertinoIcons.square,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _showGuide ? "Guide: ON" : "Guide: OFF",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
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



// pill helper (ratio)
  Widget _ratioPill(String label) {
    final selected = _targetRatio == label;
    return GestureDetector(
      onTap: () => setState(() => _targetRatio = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected ? const LinearGradient(colors: [_Neon.accent, _Neon.secondary]) : null,
          color: selected ? null : Colors.white.withOpacity(.06),
          border: Border.all(color: selected ? Colors.transparent : Colors.white12),
          boxShadow: selected
              ? [
            BoxShadow(
              color: _Neon.accent.withOpacity(.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            )
          ]
              : const [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white70,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }


// mini floating action button (neon)
  Widget _fabMini({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [_Neon.accent, _Neon.secondary]),
        ),
        child: Icon(icon, color: Colors.black, size: 20),
      ),
    );
  }




// ======= Mode Toggle / Styles / Editor (NEON) =======
Widget _modeToggle() {
  return FadeInUp(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _Neon.glass(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.slider_horizontal_3,
                  color: Colors.amberAccent, size: 18),
              const SizedBox(width: 8),
              const Text(
                "Prompt Mode",
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              SizedBox(
                height: 34,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _advanceMode ? 1 : 0,
                  backgroundColor: Colors.white.withOpacity(.06),
                  thumbColor: _Neon.accent,
                  children: const {
                    0: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text("Presets", style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    1: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text("Custom", style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  },
                  onValueChanged: (v) => setState(() => _advanceMode = (v == 1)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quick tools row
          Row(
            children: [
              // paste prompt (clipboard) – hanya aktif di Custom
              Opacity(
                opacity: _advanceMode ? 1 : .45,
                child: IgnorePointer(
                  ignoring: !_advanceMode,
                  child: _miniButton(
                    icon: CupertinoIcons.doc_on_clipboard,
                    label: "Paste Prompt",
                    color: const Color(0xFF6E7CFF),
                    onTap: () async {
                      final data = await Clipboard.getData('text/plain');
                      final txt = (data?.text ?? '').trim();
                      if (txt.isEmpty) {
                        _snack("Clipboard is empty");
                        return;
                      }
                      setState(() => _controller.text = txt);
                      HapticFeedback.selectionClick();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // show current word count (only in Custom)
              if (_advanceMode)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white.withOpacity(.06),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    "${_controller.text.trim().split(RegExp(r'\\s+')).where((w) => w.isNotEmpty).length} words",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              const Spacer(),
              // helper tip
              Text(
                _advanceMode
                    ? "Write prompt"
                    : "Pick a style first, tweak later",
                style: const TextStyle(
                    color: Colors.white38, fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}


Widget _stylesPager() {
    if (_prompts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CupertinoActivityIndicator(radius: 14)),
      );
    }

    // posisi awal wheel = yang sedang terpilih (kalau ada)
    final initialIndex = (_selectedId == null)
        ? 0
        : _prompts.indexWhere((m) => m["id"] == _selectedId);
    final safeInitial = (initialIndex < 0) ? 0 : initialIndex;

    // controller lokal untuk wheel (beda dari _pageCtrl agar UI benar2 beda)
    final wheelCtrl = FixedExtentScrollController(initialItem: safeInitial);

    // helper untuk dapat item saat ini
    Map<String, dynamic> currentItem() =>
        _prompts[(wheelCtrl.selectedItem < 0 ? 0 : wheelCtrl.selectedItem) % _prompts.length];

    return Column(
      children: [
        // Header
        Row(
          children: [
            const Text(
              "Browse Styles",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: .3,
              ),
            ),
            const Spacer(),
            // simple counter
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.06),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                "${safeInitial + 1}/${_prompts.length}",
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Wheel / Coverflow selector
        SizedBox(
          height: 240,
          child: ListWheelScrollView.useDelegate(
            physics: const FixedExtentScrollPhysics(),
            controller: wheelCtrl,
            perspective: .003,
            diameterRatio: 2.2,
            itemExtent: 118,
            onSelectedItemChanged: (i) {
              final m = _prompts[i];
              setState(() {
                _selectedId = m["id"] as int;
                _selectedText = m["text"] as String;
              });
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: _prompts.length,
              builder: (context, i) {
                final m = _prompts[i];
                final selected = (_selectedId == m["id"]);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: _buildWheelCard(m: m, selected: selected),
                );
              },
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Actions: Shuffle & Use
        Row(
          children: [
            // shuffle: pseudo-random tanpa import dart:math
            _navIcon(CupertinoIcons.shuffle, onTap: () {
              if (_prompts.isEmpty) return;
              final r = DateTime.now().microsecondsSinceEpoch % _prompts.length;
              wheelCtrl.jumpToItem(r);
              final m = _prompts[r];
              setState(() {
                _selectedId = m["id"] as int;
                _selectedText = m["text"] as String;
              });
              HapticFeedback.lightImpact();
              _showPromptDetail(m["text"] as String);
              ReviewAppGlobal();
            }),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _Neon.accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 10,
                ),
                onPressed: () {
                  final m = currentItem();
                  setState(() {
                    _selectedId = m["id"] as int;
                    _selectedText = m["text"] as String;
                  });
                  HapticFeedback.selectionClick();
                  _showPromptDetail(m["text"] as String);
                  ReviewAppGlobal();
                },
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text("Use this Style", style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWheelCard({
    required Map<String, dynamic> m,
    required bool selected,
  }) {
    final text = m["text"] as String;
    final title = _titleFromPrompt(text);
    final icon = _iconForPrompt(text);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: selected
              ? const [Color(0xFF5B9BFF), Color(0xFF945CFF)]
              : const [Color(0xFF1A1B20), Color(0xFF202127)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: selected
            ? [
          BoxShadow(
            color: _Neon.accent.withOpacity(.40),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ]
            : const [],
        border: Border.all(
          color: selected ? _Neon.accent : Colors.white10,
          width: selected ? 1.6 : 1.0,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        leading: Icon(icon, color: Colors.white, size: 22),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        subtitle: Row(
          children: [
            _neonChip('Neon'),
            const SizedBox(width: 6),
            _neonChip('9:16'),
          ],
        ),
        trailing: const Icon(CupertinoIcons.chevron_up_chevron_down, color: Colors.white54, size: 18),
        onTap: () {
          setState(() {
            _selectedId = m["id"] as int;
            _selectedText = text;
          });
          HapticFeedback.lightImpact();
          _showPromptDetail(text);
          ReviewAppGlobal();
        },
      ),
    );
  }

  Widget _advanceEditor() {
    return FadeInUp(
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: TextField(
          controller: _controller,
          maxLines: 6,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Write your car-portrait prompt…",
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: _Neon.panel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            enabledBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white12),
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
  }

  // ======= History Carousel (NEW) =======
  Widget _historyCarousel() {
    if (_history.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text("Recent", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            const Spacer(),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
              child: const Text("View All", style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: _historyCtrl,
            itemCount: _history.length,
            itemBuilder: (context, i) {
              final it = _history[i];
              final page = _historyCtrl.hasClients ? (_historyCtrl.page ?? _historyCtrl.initialPage.toDouble()) : 0.0;
              final delta = (i - page).abs();
              final scale = (1.0 - (delta * 0.12)).clamp(0.88, 1.0);
              return Transform.scale(
                scale: scale,
                child: GestureDetector(
                  onTap: () => _openHistoryFullscreen(it),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: _Neon.glass(radius: 16),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned.fill(child: Image.network(it.url, fit: BoxFit.cover)),
                        Positioned(
                          left: 10, right: 10, bottom: 10,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _titleFromPrompt(it.prompt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    shadows: [Shadow(blurRadius: 8, color: Colors.black87)],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _neonChip("Tap to View"),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: SmoothPageIndicator(
            controller: _historyCtrl,
            count: _history.length,
            effect: const ExpandingDotsEffect(
              dotHeight: 6, dotWidth: 6, spacing: 6,
              dotColor: Colors.white24, activeDotColor: _Neon.accent,
            ),
          ),
        ),
      ],
    );
  }

  // ======= Neon Dock (sticky CTA) =======
  Widget _neonDock({required bool canGenerate, required VoidCallback? onPressed}) {
    final label = _busy
        ? "Process…"
        : (canGenerate ? "Generate" : "Choose");

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
        decoration: BoxDecoration(
          color: _Neon.panel.withOpacity(.85),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.35), blurRadius: 22, offset: const Offset(0, 10))],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              _stepPill(icon: CupertinoIcons.photo, label: _pickedBytes == null ? "Image" : "Image ✓"),
              const SizedBox(width: 8),
              _stepPill(icon: CupertinoIcons.square_list, label: _hasPromptSelection ? "Style ✓" : "Style"),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: onPressed,
                icon: Icon(_busy ? CupertinoIcons.time : Icons.auto_awesome_rounded, color: Colors.black),
                label: Text(label, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _Neon.accent,
                  elevation: canGenerate ? 12 : 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepPill({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ======= Loading Overlay =======
  Widget _loadingOverlay() {
    return Container(
      color: Colors.black54,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoActivityIndicator(radius: 16),
            SizedBox(height: 10),
            Text("✨ Generating your Car Portrait…",
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  // ======= Prompt Detail =======
  void _showPromptDetail(String txt) {
    if (txt.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: _Neon.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 12),
            Row(
              children: const [
                Icon(CupertinoIcons.text_insert, color: Colors.amberAccent, size: 18),
                SizedBox(width: 8),
                Text("Prompt", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1014),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: SelectableText(txt, style: const TextStyle(color: Colors.white70, height: 1.25)),
            ),
          ],
        ),
      ),
    );
  }

  // ======= Preflight (NEW) =======
  Future<bool?> _showPreflightSheet() {
    final prompt = _advanceMode ? _controller.text.trim() : (_selectedText ?? "");
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _Neon.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 12),
              const Text("Preflight", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stepPill(icon: CupertinoIcons.photo, label: _pickedBytes == null ? "Image • Missing" : "Image • Ready"),
                  const SizedBox(width: 8),
                  _stepPill(icon: CupertinoIcons.square_list, label: _hasPromptSelection ? "Style • Ready" : "Style • Missing"),
                  const Spacer(),
                  _neonChip('9:16'),
                ],
              ),
              const SizedBox(height: 12),
              if (prompt.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: SelectableText(prompt, style: const TextStyle(color: Colors.white70, height: 1.25)),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white24),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text("Review Again"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _Neon.accent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text("Generate"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======= Result Popup (NEW) =======
  void _openResultShowcase({
    required String outputUrl,
    required String prompt,
    required Uint8List beforeBytes,
  }) {
    showGeneralDialog(
      context: context,
      barrierLabel: 'result',
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(.75),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) {
        return _ResultShowcase(
          imageUrl: outputUrl,
          before: beforeBytes,
          prompt: prompt,
        );
      },
    );
  }

  // ===== History → Fullscreen =====
  void _openHistoryFullscreen(_HistoryItem it) {
    Uint8List? before;
    try { before = base64Decode(it.inputBase64); } catch (_) {}
    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.fade,
        child: FullscreenResultView(
          before: before != null ? Image.memory(before, fit: BoxFit.contain) : Image.network(it.url, fit: BoxFit.contain),
          after: Image.network(it.url, fit: BoxFit.contain),
          savedFilePath: null,
        ),
      ),
    );
    ReviewAppGlobal();
  }

  // ===== small UI parts =====
  Widget _miniButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: [color.withOpacity(.95), color.withOpacity(.65)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: color.withOpacity(.35), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navIcon(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white.withOpacity(.06),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _neonChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }

  Widget _styleButton({
    required int id,
    required String promptText,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final title = _titleFromPrompt(promptText);
    final icon = _iconForPrompt(promptText);

    return AnimatedScale(
      duration: const Duration(milliseconds: 140),
      scale: selected ? 1.03 : 1.0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: selected ? const [Color(0xFF5B9BFF), Color(0xFF945CFF)] : const [Color(0xFF1A1B20), Color(0xFF202127)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            boxShadow: selected ? [BoxShadow(color: _Neon.accent.withOpacity(.45), blurRadius: 18, offset: const Offset(0, 8))] : const [],
            border: Border.all(color: selected ? _Neon.accent : Colors.white10, width: selected ? 1.6 : 1.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: selected ? Colors.white : Colors.white70, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: selected ? Colors.white : Colors.white70, fontWeight: FontWeight.w800, fontSize: 12.8, height: 1.15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _neonChip('Neon'),
                    const SizedBox(width: 6),
                    _neonChip('9:16'),
                    const Spacer(),
                    const Icon(CupertinoIcons.chevron_right_2, size: 16, color: Colors.white54),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ====== RESULT SHOWCASE (full-screen popup) ======
class _ResultShowcase extends StatelessWidget {
  final String imageUrl;
  final Uint8List before;
  final String prompt;

  const _ResultShowcase({
    required this.imageUrl,
    required this.before,
    required this.prompt,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withOpacity(.85),
      body: SafeArea(
        child: Stack(
          children: [
            // Gambar
            Positioned.fill(
              child: Hero(
                tag: "result_${imageUrl.hashCode}",
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),

            // Header chip
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF121826).withOpacity(.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "Result — Neon Car Portrait",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(CupertinoIcons.xmark_circle_fill, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom dock (aman dari overflow)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF121826).withOpacity(.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: _ghostBtn(
                          icon: Icons.fullscreen,
                          label: "Fullscreen",
                          onTap: () {
                            Navigator.push(
                              context,
                              PageTransition(
                                type: PageTransitionType.fade,
                                child: FullscreenResultView(
                                  before: Image.memory(before, fit: BoxFit.contain),
                                  after: Image.network(imageUrl, fit: BoxFit.contain),
                                  savedFilePath: null,
                                ),
                              ),
                            );
                            ReviewAppGlobal();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ghostBtn(
                          icon: CupertinoIcons.text_insert,
                          label: "Prompt",
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: const Color(0xFF121826),
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                              ),
                              builder: (_) => Padding(
                                padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: Colors.white24,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Prompt Used",
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0F1014),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.white12),
                                      ),
                                      child: SelectableText(
                                        prompt,
                                        style: const TextStyle(color: Colors.white70, height: 1.25),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _primaryBtn(
                          label: "Done",
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tombol sekunder (glass)
  Widget _ghostBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withOpacity(.06),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tombol utama (fill) juga dibikin fleksibel
  Widget _primaryBtn({required String label, required VoidCallback onPressed}) {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(CupertinoIcons.check_mark_circled_solid, color: Colors.black),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E7F2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 10,
        ),
      ),
    );
  }
}

// ===== History model (private to this file) =====
class _HistoryItem {
  final String url;
  final String prompt;
  final String inputBase64;
  final int createdAt;

  _HistoryItem({
    required this.url,
    required this.prompt,
    required this.inputBase64,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    "url": url,
    "prompt": prompt,
    "inputBase64": inputBase64,
    "createdAt": createdAt,
  };

  factory _HistoryItem.fromJson(Map<String, dynamic> m) => _HistoryItem(
    url: m["url"] as String,
    prompt: m["prompt"] as String,
    inputBase64: m["inputBase64"] as String,
    createdAt: (m["createdAt"] as num).toInt(),
  );
}

/// ===== Paywall Promo Popup (included so this file is standalone) =====
class PremiumAdPopup extends StatefulWidget {
  final VoidCallback onPurchase;
  final VoidCallback onClose;

  const PremiumAdPopup({
    super.key,
    required this.onPurchase,
    required this.onClose,
  });

  @override
  State<PremiumAdPopup> createState() => _PremiumAdPopupState();
}

class _PremiumAdPopupState extends State<PremiumAdPopup> {
  late VideoPlayerController _controller;
  bool _showClose = false;
  VoidCallback? _premiumSub;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.asset("assets/video.mp4")
      ..initialize().then((_) {
        _controller
          ..setLooping(true)
          ..setVolume(0)
          ..play();
        if (mounted) setState(() {});
      });

    // Allow closing after a few seconds
    Timer(const Duration(seconds: 7), () {
      if (mounted) setState(() => _showClose = true);
    });

    // Auto-close if premium becomes true (e.g., purchase finished in background)
    _premiumSub = () {
      final isPro = premiumListenable.value;
      if (isPro && mounted) Navigator.of(context).pop(true);
    };
    premiumListenable.addListener(_premiumSub!);
  }

  @override
  void dispose() {
    premiumListenable.removeListener(_premiumSub!);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87.withOpacity(0.9),
      body: Stack(
        children: [
          Center(
            child: _controller.value.isInitialized
                ? AspectRatio(
              aspectRatio: _controller.value.aspectRatio,
              child: VideoPlayer(_controller),
            )
                : const CupertinoActivityIndicator(radius: 16),
          ),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton.filled(
                    borderRadius: BorderRadius.circular(12),
                    onPressed: widget.onPurchase,
                    child: const Text("Upgrade to Premium",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                // Provide a RESTORE button for reviewers
                SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () async {
                      final ok = await restorePurchases();
                      if (mounted) Navigator.of(context).pop(ok);
                    },
                    child: const Text("Restore Purchases",
                        style: TextStyle(color: Colors.white70)),
                  ),
                ),
                const SizedBox(height: 8),
                if (_showClose)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    onPressed: widget.onClose,
                    child: const Text("Close", style: TextStyle(color: Colors.white70)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ===== Neon Theme Helpers & Backdrop =====
class _Neon {
  static const bg = Color(0xFF0A0E14);
  static const panel = Color(0xFF121826);
  static const accent = Color(0xFF00E7F2);
  static const secondary = Color(0xFF8A5CF6);

  static BoxDecoration glass({double radius = 18}) => BoxDecoration(
    color: panel.withOpacity(.72),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Colors.white10),
    boxShadow: [
      BoxShadow(color: Colors.black.withOpacity(.25), blurRadius: 18, offset: const Offset(0, 8)),
    ],
  );
}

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
      colors: [_Neon.secondary.withOpacity(.18), Colors.transparent],
      radius: 0.75,
      center: const Alignment(-.8, -.9),
    ).createShader(rect);

    final g2 = RadialGradient(
      colors: [_Neon.accent.withOpacity(.16), Colors.transparent],
      radius: 0.8,
      center: const Alignment(.9, .8),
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
