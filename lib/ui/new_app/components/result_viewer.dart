import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gallery_saver/gallery_saver.dart';
import 'package:image_compare_slider/image_compare_slider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../theme.dart';

class ResultViewer extends StatelessWidget {
  final Image before;
  final Image after;
  final String? savedFilePath;

  const ResultViewer({
    super.key,
    required this.before,
    required this.after,
    this.savedFilePath,
  });

  Future<String?> _ensureLocalPath(BuildContext context) async {
    if (savedFilePath != null && await File(savedFilePath!).exists()) {
      return savedFilePath!;
    }

    final fromAfter = await _resolveImageToTemp(after);
    if (fromAfter != null) return fromAfter;

    final fromBefore = await _resolveImageToTemp(before);
    if (fromBefore != null) return fromBefore;

    _snack(context, "❌ No image available to export");
    return null;
  }

  Future<String?> _resolveImageToTemp(Image img) async {
    final provider = img.image;
    try {
      final dir = await getTemporaryDirectory();
      final fileName = 'midjourney_studio_${DateTime.now().millisecondsSinceEpoch}.jpg';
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
  }

  Future<void> _saveToGallery(BuildContext context) async {
    final path = await _ensureLocalPath(context);
    if (path == null) return;
    final success = await GallerySaver.saveImage(path, albumName: "Midjourney Studio");
    _snack(context, success == true ? "✅ Saved to Gallery!" : "❌ Failed to save");
  }

  Future<void> _shareImage(BuildContext context) async {
    final path = await _ensureLocalPath(context);
    if (path == null) return;
    await Share.shareXFiles(
      [XFile(path)],
      text: "Created with Midjourney Studio",
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          "Result",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: AppTheme.glassLow(radius: 16),
                  child: ImageCompareSlider(
                    itemOne: before,
                    itemTwo: after,
                    dividerColor: Colors.white,
                    dividerWidth: 2.5,
                    handleColor: AppTheme.accent,
                    fillHandle: true,
                  ),
                ),
              ),
            ),
          ),

          Align(
            alignment: Alignment.topCenter,
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                "Slide to Compare",
                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface.withOpacity(0.95),
                border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(CupertinoIcons.arrow_down_circle),
                        label: const Text("Save"),
                        onPressed: () => _saveToGallery(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: BorderSide(color: Colors.white.withOpacity(0.2)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(CupertinoIcons.share),
                        label: const Text("Share"),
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
