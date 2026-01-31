import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../components/studio_scaffold.dart';
import '../components/result_viewer.dart';
import '../theme.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  static const _historyKey = 'ai_toys_history_v1';
  List<_HistoryItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_historyKey) ?? [];
      final list = <_HistoryItem>[];
      for (final s in raw) {
        try {
          final m = jsonDecode(s) as Map<String, dynamic>;
          list.add(_HistoryItem.fromJson(m));
        } catch (_) {}
      }
      // Sort newest first
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (mounted) {
        setState(() {
          _items = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clearHistory() async {
     final prefs = await SharedPreferences.getInstance();
     await prefs.remove(_historyKey);
     setState(() => _items = []);
  }

  @override
  Widget build(BuildContext context) {
    return StudioScaffold(
      appBar: AppBar(
        title: Text(
          "History",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.trash, size: 20),
            onPressed: _items.isEmpty ? null : _clearHistory,
          )
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : _items.isEmpty
              ? _emptyState()
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      return _HistoryCard(
                        item: _items[index],
                        onTap: () => _openDetail(_items[index]),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(CupertinoIcons.photo_on_rectangle, size: 64, color: Colors.white.withOpacity(0.2)),
          const SizedBox(height: 16),
          const Text(
            "No history yet",
            style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _openDetail(_HistoryItem item) {
    Uint8List? beforeBytes;
    try {
      beforeBytes = base64Decode(item.inputBase64);
    } catch (_) {}

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultViewer(
          before: beforeBytes != null
              ? Image.memory(beforeBytes, fit: BoxFit.contain)
              : Image.network(item.url, fit: BoxFit.contain),
          after: Image.network(item.url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final _HistoryItem item;
  final VoidCallback onTap;

  const _HistoryCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.glass(radius: 12),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              item.url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image, color: Colors.white24)),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Text(
                  _formatDate(item.createdAt),
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(int millis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    return "${dt.day}/${dt.month}/${dt.year}";
  }
}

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

  factory _HistoryItem.fromJson(Map<String, dynamic> json) {
    return _HistoryItem(
      url: json['url'] ?? '',
      prompt: json['prompt'] ?? '',
      inputBase64: json['inputBase64'] ?? '',
      createdAt: json['createdAt'] ?? 0,
    );
  }
}
