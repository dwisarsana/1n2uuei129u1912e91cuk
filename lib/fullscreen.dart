import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gallery_saver/gallery_saver.dart';
import 'package:image_compare_slider/image_compare_slider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

/// ===== Neon Theme (local, biar file ini mandiri) =====
class _Neon {
  static const bg = Color(0xFF0A0E14);
  static const panel = Color(0xFF121826);
  static const accent = Color(0xFF00E7F2);
  static const secondary = Color(0xFF8A5CF6);

  static BoxDecoration glass({double radius = 14, double opacity = .90}) =>
      BoxDecoration(
        color: _Neon.panel.withOpacity(opacity),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      );
}

/// Fullscreen slider view (Before ↔ After) — neon aligned
class FullscreenResultView extends StatelessWidget {
  final Image before;
  final Image after;
  final String? savedFilePath; // jika ada, dipakai langsung

  const FullscreenResultView({
    super.key,
    required this.before,
    required this.after,
    this.savedFilePath,
  });

  // ===== Helpers: pastikan ada file lokal untuk disimpan/di-share =====

  Future<String?> _ensureLocalPath(BuildContext context) async {
    // 1) Jika sudah ada file path dari luar dan filenya ada → pakai
    if (savedFilePath != null && await File(savedFilePath!).exists()) {
      return savedFilePath!;
    }

    // 2) Coba materialize dari 'after' lebih dulu, lalu fallback ke 'before'
    final fromAfter = await _resolveImageToTemp(after);
    if (fromAfter != null) return fromAfter;

    final fromBefore = await _resolveImageToTemp(before);
    if (fromBefore != null) return fromBefore;

    // 3) Gagal total
    _snack(context, "❌ No image available to export");
    return null;
  }

  Future<String?> _resolveImageToTemp(Image img) async {
    final provider = img.image;
    try {
      final dir = await getTemporaryDirectory();
      final fileName = 'ai_toys_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final outPath = '${dir.path}/$fileName';

      if (provider is NetworkImage) {
        final res = await http.get(Uri.parse(provider.url));
        if (res.statusCode == 200) {
          final f = File(outPath);
          await f.writeAsBytes(res.bodyBytes);
          return outPath;
        }
        return null;
      } else if (provider is MemoryImage) {
        final f = File(outPath);
        await f.writeAsBytes(provider.bytes);
        return outPath;
      } else if (provider is FileImage) {
        final p = provider.file.path;
        if (await File(p).exists()) return p;
        return null;
      } else {
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    // ignore: avoid_print
  }

  // ===== Actions =====

  Future<void> _saveToGallery(BuildContext context) async {
    final path = await _ensureLocalPath(context);
    if (path == null) return;
    final success = await GallerySaver.saveImage(path, albumName: "AI Toys");
    _snack(context, success == true ? "✅ Saved to Gallery!" : "❌ Failed to save");
  }

  Future<void> _shareImage(BuildContext context) async {
    final path = await _ensureLocalPath(context);
    if (path == null) return;
    await Share.shareXFiles(
      [XFile(path)],
      text: "✨ Check out my AI portrait!",
    );
  }

  // ===== UI =====

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Neon.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            colors: [_Neon.accent, _Neon.secondary],
          ).createShader(r),
          child: const Text(
            "Before ↔ After",
            style: TextStyle(
              color: Colors.white, // tetap perlu agar ShaderMask bekerja
              fontWeight: FontWeight.w900,
              letterSpacing: .5,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // ===== Image Comparison =====
          Positioned.fill(
            child: Padding(
              // beri padding kecil agar slider tidak “nempel” tepi
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ImageCompareSlider(
                  itemOne: before,
                  itemTwo: after,
                  dividerColor: Colors.white,
                  dividerWidth: 2.5,
                  handleColor: _Neon.accent,
                ),
              ),
            ),
          ),

          // ===== Floating hint (glass) =====
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: _Neon.glass(radius: 12, opacity: .85),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(CupertinoIcons.arrow_left_right, size: 16, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    "Slide to Compare",
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ===== CTA (Save & Share) — glass dock, aman dari RenderFlex =====
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: _Neon.glass(radius: 14, opacity: .92),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _Neon.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 10,
                        ),
                        icon: const Icon(CupertinoIcons.arrow_down_circle, color: Colors.black),
                        label: const Text(
                          "Save",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        onPressed: () => _saveToGallery(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(CupertinoIcons.share),
                        label: const Text(
                          "Share",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        onPressed: () => _shareImage(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
