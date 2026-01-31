import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../apikey/api.dart';
import '../../../src/constant.dart';
import '../components/command_bar.dart';
import '../components/input_panel.dart';
import '../components/parameter_drawer.dart';
import '../components/result_viewer.dart';
import '../components/studio_scaffold.dart';
import '../theme.dart';

class StudioTab extends StatefulWidget {
  const StudioTab({super.key});

  @override
  State<StudioTab> createState() => _StudioTabState();
}

class _StudioTabState extends State<StudioTab> {
  final _picker = ImagePicker();
  final _service = ReplicateNanoBananaService();

  // State
  Uint8List? _pickedBytes;
  double? _aspectRatio;
  String _prompt = "";
  String _styleName = "Realistic";
  String _targetRatio = "9:16";
  bool _isBusy = false;

  // History
  static const _historyKey = 'ai_toys_history_v1';

  @override
  Widget build(BuildContext context) {
    return StudioScaffold(
      body: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Creative Studio",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                _premiumBadge(),
              ],
            ),
          ),

          // Canvas Area (Scrollable)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  InputPanel(
                    imageBytes: _pickedBytes,
                    aspectRatio: _aspectRatio,
                    onClear: _clearImage,
                    onPickImage: _pickImage,
                  ),
                  const SizedBox(height: 100), // Space for bottom sheet/command bar
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CommandBar(
        prompt: _prompt,
        styleName: _styleName,
        isBusy: _isBusy,
        onEditPrompt: _showParameterDrawer,
        onSelectStyle: _navigateToExplore, // This will be handled by parent or different flow?
        // For now, I'll just show a toast or basic selector.
        // Ideally, this switches to Explore tab. But since tabs are siblings, I might need a way to communicate.
        // Or I can open a modal "Style Selector".
        onGenerate: _startGeneration,
      ),
    );
  }

  Widget _premiumBadge() {
    return ValueListenableBuilder<bool>(
      valueListenable: premiumListenable,
      builder: (context, isPremium, _) {
        if (!isPremium) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.auroraTeal, AppTheme.auroraLavender],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            "PRO",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        );
      },
    );
  }

  // Logic

  void _clearImage() {
    setState(() {
      _pickedBytes = null;
      _aspectRatio = null;
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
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
    } catch (e) {
      debugPrint("Pick image error: $e");
    }
  }

  void _showParameterDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ParameterDrawer(
        initialPrompt: _prompt,
        initialRatio: _targetRatio,
        onApply: (p, r) {
          setState(() {
            _prompt = p;
            _targetRatio = r;
          });
        },
      ),
    );
  }

  void _navigateToExplore() {
    // For now, simpler: Show a SnackBar saying "Go to Explore tab"
    // or ideally, we'd have a callback to switch tabs.
    // But sticking to the requirements, let's make it a simple "Style" modal for now if needed,
    // or just let the user type.
    // Or even better: open a bottom sheet with the presets!

    // I'll show a "Tip" snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Visit the Explore tab to find styles!"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _startGeneration() async {
    if (_pickedBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Please select an image first")),
      );
      return;
    }

    if (_prompt.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Please enter a prompt or choose a style")),
      );
      return;
    }

    // Paywall Check
    final hasPremium = await checkPremium();
    if (!hasPremium) {
      // Show Paywall
       final upgraded = await presentPaywall();
       if (!upgraded) {
         // Show ad if not upgraded? Logic in ToysScreen was ensurePremium -> if fail return.
         // But logic says: "Monetization hooks check: Pastikan paywall/ad muncul sesuai logic existing"
         // Logic existing: if not premium, show paywall dialog.
         // Also AdMob interstitial.
         return;
       }
    }

    setState(() => _isBusy = true);

    try {
      final url = await _service.generate(bytes: _pickedBytes!, prompt: _prompt);

      if (!mounted) return;
      setState(() => _isBusy = false);

      if (url != null) {
        _saveToHistory(url, _prompt, _pickedBytes!);
        _openResult(url);
      } else {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("❌ Generation failed. Please try again.")),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _saveToHistory(String url, String prompt, Uint8List inputBytes) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];

    final item = {
      "url": url,
      "prompt": prompt,
      "inputBase64": base64Encode(inputBytes),
      "createdAt": DateTime.now().millisecondsSinceEpoch,
    };

    final list = raw.map((e) => jsonDecode(e)).toList();
    list.insert(0, item);
    if (list.length > 20) {
      list.removeLast(); // Keep max 20
    }

    final encoded = list.map((e) => jsonEncode(e)).toList();
    await prefs.setStringList(_historyKey, encoded.cast<String>());
  }

  void _openResult(String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultViewer(
          before: Image.memory(_pickedBytes!, fit: BoxFit.contain),
          after: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
    ReviewAppGlobal(); // Trigger ad/review logic
  }
}
