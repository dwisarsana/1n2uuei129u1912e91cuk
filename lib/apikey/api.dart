import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ReplicateNanoBananaService {

  static String get _apiToken = "dummy";

  static const _model = "google/nano-banana";

  final _client = http.Client();

  /// Generate or transform image with nano-banana
  Future<String?> generate({
    required Uint8List bytes,
    required String prompt,
  }) async {
    try {
      debugPrint("[Replicate][NanoBanana] Converting image to base64 data-url");
      final base64Image = base64Encode(bytes);
      final dataUrl = "data:image/png;base64,$base64Image";

      final uri = Uri.parse("https://api.replicate.com/v1/predictions");

      final body = {
        "version": _model,
        "input": {
          "prompt": prompt,
          "image_input": [dataUrl], // bisa multiple data-url kalau perlu
          "output_format": "jpg",
          "output_quality": 100
        }
      };

      final res = await http.post(
        uri,
        headers: {
          "Authorization": "Bearer $_apiToken",
          "Content-Type": "application/json",
          "Prefer": "wait"
        },
        body: jsonEncode(body),
      );

      debugPrint("[Replicate][NanoBanana] status=${res.statusCode}");
      debugPrint("[Replicate][NanoBanana] body=${res.body}");

      if (res.statusCode != 201 && res.statusCode != 200) return null;

      final data = jsonDecode(res.body);
      final output = data["output"];
      if (output is List && output.isNotEmpty) {
        return output[0] as String;
      } else if (output is String) {
        return output;
      }
      return null;
    } catch (e, st) {
      debugPrint("[Replicate][NanoBanana] ERROR: $e\n$st");
      return null;
    }
  }

  Future<Uint8List?> downloadBytes(String url) async {
    try {
      final res = await _client.get(Uri.parse(url));
      if (res.statusCode == 200) return res.bodyBytes;
      return null;
    } catch (e, st) {
      debugPrint("[Replicate][NanoBanana] ERROR downloadBytes: $e\n$st");
      return null;
    }
  }
}
