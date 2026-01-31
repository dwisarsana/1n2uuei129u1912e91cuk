import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gallery_saver/gallery_saver.dart';
import 'package:http/http.dart' as http;
import 'package:page_transition/page_transition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import '../fullscreen.dart';
import '../src/constant.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _historyKey = 'ai_toys_history_v1';

  final _scrollCtrl = ScrollController();
  bool _loading = true;
  bool _descending = true; // newest first
  List<_HistoryItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    final list = <_HistoryItem>[];
    for (final s in raw) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        list.add(_HistoryItem.fromJson(m));
      } catch (_) {}
    }
    list.sort((a, b) => (_descending ? b.createdAt : a.createdAt)
        .compareTo(_descending ? a.createdAt : b.createdAt));
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _Neon.panel,
        title: const Text("Clear History",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: const Text(
          "This will delete all generated results from history.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Clear"),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    setState(() => _items.clear());
  }

  Future<void> _deleteItem(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    if (index < 0 || index >= _items.length) return;

    setState(() => _items.removeAt(index));

    // tulis ulang seluruh list
    final newList = _items.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_historyKey, newList);
  }

  Future<String?> _downloadToTemp(String url) async {
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) return null;
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/ai_toys_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await f.writeAsBytes(res.bodyBytes);
      return f.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveImage(_HistoryItem it) async {
    final path = await _downloadToTemp(it.url);
    if (path == null) {
      _snack("❌ Failed to download image");
      return;
    }
    final ok = await GallerySaver.saveImage(path, albumName: "AI Toys");
    _snack(ok == true ? "✅ Saved to Gallery!" : "❌ Failed to save");
  }

  Future<void> _shareImage(_HistoryItem it) async {
    final path = await _downloadToTemp(it.url);
    if (path == null) {
      _snack("❌ Failed to download image");
      return;
    }
    await Share.shareXFiles([XFile(path)], text: "AI Car Owner — Neon Portrait");
  }

  void _openFullscreen(_HistoryItem it) {
    Uint8List? before;
    try {
      before = base64Decode(it.inputBase64);
    } catch (_) {}
    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.fade,
        child: FullscreenResultView(
          before: before != null
              ? Image.memory(before, fit: BoxFit.contain)
              : Image.network(it.url, fit: BoxFit.contain),
          after: Image.network(it.url, fit: BoxFit.contain),
          savedFilePath: null,
        ),
      ),
    );
    ReviewAppGlobal();
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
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
            "History",
            style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white),
          ),
        ),
        actions: [
          IconButton(
            tooltip: _descending ? "Newest first" : "Oldest first",
            onPressed: () {
              setState(() => _descending = !_descending);
              _load();
            },
            icon: const Icon(CupertinoIcons.sort_down),
          ),
          IconButton(
            tooltip: "Clear all",
            onPressed: _items.isEmpty ? null : _clearAll,
            icon: const Icon(CupertinoIcons.trash),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          const _NeonBackdrop(),
          RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CupertinoActivityIndicator(radius: 16))
                : _items.isEmpty
                ? _emptyState()
                : GridView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemCount: _items.length,
              itemBuilder: (context, i) {
                final it = _items[i];
                return _historyCard(it, i);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(CupertinoIcons.cube_box, color: Colors.white24, size: 56),
            SizedBox(height: 12),
            Text(
              "No history yet",
              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 6),
            Text(
              "Your generated car portraits will be saved here.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyCard(_HistoryItem it, int index) {
    final created = DateTime.fromMillisecondsSinceEpoch(it.createdAt);
    final timeLabel =
        "${created.year}/${_two(created.month)}/${_two(created.day)} ${_two(created.hour)}:${_two(created.minute)}";

    return GestureDetector(
      onTap: () => _openFullscreen(it),
      onLongPress: () => _showItemActions(it, index),
      child: Container(
        decoration: _Neon.glass(radius: 16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // preview
            Positioned.fill(
              child: Hero(
                tag: "hist_${it.createdAt}_${it.url}",
                child: Image.network(it.url, fit: BoxFit.cover),
              ),
            ),

            // top chip (waktu) — dibatasi kanan-kiri agar aman
            Positioned(
              left: 10,
              right: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(.45),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24, width: .8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.time, size: 14, color: Colors.white70),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        timeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // bottom overlay — judul + tombol More saja
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(.8), Colors.black.withOpacity(.15)],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _titleFromPrompt(it.prompt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Tombol More di pojok kanan → buka bottom sheet aksi
                    Align(
                      alignment: Alignment.centerRight,
                      child: _softBtn(
                        icon: CupertinoIcons.ellipsis_circle,
                        label: "More",
                        onTap: () => _showItemActions(it, index),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  // ===== Title parsed from JSON: "Style & Mood" + Vehicle model =====
  String _titleFromPrompt(String p) {
    final moodMatch = RegExp(r'Style\s*&\s*Mood:\s*([^\.\n]+)').firstMatch(p);
    final vehicleMatch = RegExp(r'Vehicle\s*\((?:Sports Car|Motorcycle|Sports Cars)\):\s*([^\.\n]+)')
        .firstMatch(p);

    String mood = moodMatch?.group(1)?.trim() ?? '';
    String vehicleRaw = vehicleMatch?.group(1)?.trim() ?? '';
    String vehicle = vehicleRaw.isEmpty ? '' : vehicleRaw.split(',').first.trim();

    if (mood.isEmpty && vehicle.isEmpty) return "Car Portrait";
    if (mood.isNotEmpty && vehicle.isNotEmpty) return "$mood • $vehicle";
    return mood.isNotEmpty ? mood : vehicle;
  }

  Future<void> _showPrompt(String txt) async {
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
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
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
              child: SelectableText(
                txt,
                style: const TextStyle(color: Colors.white70, height: 1.25),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showItemActions(_HistoryItem it, int index) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: _Neon.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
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
              ListTile(
                leading: const Icon(CupertinoIcons.square_arrow_down, color: Colors.white),
                title: const Text("Save to Gallery", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _saveImage(it);
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.share, color: Colors.white),
                title: const Text("Share Image", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _shareImage(it);
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.text_insert, color: Colors.white),
                title: const Text("View Prompt", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _showPrompt(it.prompt);
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.trash, color: Colors.redAccent),
                title: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteItem(index);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _softBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white.withOpacity(.08),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _Neon.accent, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  String _two(int n) => n.toString().padLeft(2, '0');
}

// model yg sama dengan ToysScreen (tanpa underscore agar reusable jika mau)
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

/// ===== Neon Theme Helpers & Backdrop (same palette as ToysScreen) =====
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
      colors: [
        _Neon.secondary.withOpacity(.18),
        Colors.transparent,
      ],
      radius: 0.75,
      center: const Alignment(-.8, -.9),
    ).createShader(rect);

    final g2 = RadialGradient(
      colors: [
        _Neon.accent.withOpacity(.16),
        Colors.transparent,
      ],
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