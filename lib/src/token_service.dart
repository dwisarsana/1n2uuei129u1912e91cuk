import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenService {
  // Mapping jumlah token per subscription plan
  static const Map<String, int> tokenMapping = {
    'weekly_plan': 100,
    'monthly_plan': 500,
    'yearly_plan': 2000,
  };

  static const String _tokenKey = 'user_tokens';
  static const String _lastRenewalKey = 'last_renewal';

  /// Ambil jumlah token user saat ini
  static Future<int> getTokens() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_tokenKey) ?? 0;
  }

  /// Update token sesuai subscription yang aktif
  static Future<void> syncTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final customerInfo = await Purchases.getCustomerInfo();

    if (customerInfo.entitlements.active.isNotEmpty) {
      final activeEntitlement = customerInfo.entitlements.active.values.first;
      final productId = activeEntitlement.productIdentifier;

      // Ambil jumlah default token dari mapping
      final defaultTokens = tokenMapping[productId] ?? 0;

      // Ambil tanggal renewal dari RevenueCat
      final lastRenewalDate = activeEntitlement.latestPurchaseDate;
      final lastSavedRenewal = prefs.getString(_lastRenewalKey);

      // Kalau tanggal renewal beda → reset token
      if (lastRenewalDate != lastSavedRenewal) {
        await prefs.setInt(_tokenKey, defaultTokens);
        await prefs.setString(_lastRenewalKey, lastRenewalDate ?? '');
      }
    } else {
      // Tidak ada subscription aktif → reset token ke 0
      await prefs.setInt(_tokenKey, 0);
    }
  }

  /// Gunakan 1 token (return true kalau berhasil, false kalau habis)
  static Future<bool> useToken() async {
    final prefs = await SharedPreferences.getInstance();
    int tokens = prefs.getInt(_tokenKey) ?? 0;

    if (tokens > 0) {
      tokens -= 1;
      await prefs.setInt(_tokenKey, tokens);
      return true;
    } else {
      return false;
    }
  }

  /// Tambah token (misalnya beli consumable add-on)
  static Future<void> addTokens(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    int tokens = prefs.getInt(_tokenKey) ?? 0;
    tokens += amount;
    await prefs.setInt(_tokenKey, tokens);
  }

  /// Reset token manual (opsional, bisa dipanggil saat debug)
  static Future<void> resetTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tokenKey, 0);
    await prefs.remove(_lastRenewalKey);
  }
}
