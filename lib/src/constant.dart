// lib/src/constant.dart
// RevenueCat + helper premium (iOS ready)

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admob/adsmanager.dart';

// =================== API KEYS ===================
// Ganti dengan key milikmu di RevenueCat Dashboard
const googleApiKey = 'googl_api_key';     // Android (Play Store)
const amazonApiKey = 'amazon_api_key';    // Android (Amazon)
const appleApiKey  = 'appl_KoaBNaTYcNeMUJzgOWuLjbvJZqJ'; // iOS

// =================== ENTITLEMENT ===================
const entitlementKey = 'sportcar';
const appId = 'appfb675f3beb'; // optional - jika kamu butuh

// =================== PREMIUM STATE (UI reactive) ===================
// Gunakan premiumListenable di widget untuk auto-UI update setelah beli/restore.
final ValueNotifier<bool> _premiumState = ValueNotifier<bool>(false);
ValueListenable<bool> get premiumListenable => _premiumState;

// =================== PREMIUM HELPERS ===================

/// Cek status premium dari cache RC (cepat).
Future<bool> checkPremium() async {
  try {
    final info = await Purchases.getCustomerInfo();
    final isPro = info.entitlements.active.containsKey(entitlementKey);
    _premiumState.value = isPro;
    return isPro;
  } catch (_) {
    return false;
  }
}

/// Paksa refresh status premium (invalidate RC cache).
Future<bool> checkPremiumFresh() async {
  try {
    await Purchases.invalidateCustomerInfoCache();
    final info = await Purchases.getCustomerInfo();
    final isPro = info.entitlements.active.containsKey(entitlementKey);
    _premiumState.value = isPro;
    return isPro;
  } catch (_) {
    return false;
  }
}

/// Tampilkan paywall UI (RevenueCat). Setelah ditutup, kembalikan status premium (fresh).
Future<bool> presentPaywall() async {
  await RevenueCatUI.presentPaywall(displayCloseButton: true);
  return await checkPremiumFresh();
}

/// Restore pembelian (harus ada tombol "Restore" di Settings/More).
Future<bool> restorePurchases() async {
  try {
    await Purchases.restorePurchases();
    return await checkPremiumFresh();
  } catch (_) {
    return false;
  }
}

// =================== REVIEW / ADS HELPERS ===================

/// Minta in-app review untuk user premium; jika non-premium → tampilkan iklan interstitial.
/// Tidak memaksa paywall agar tidak mengganggu flow review Apple.
Future<void> ReviewAppGlobal() async {
  try {
    final customerInfo = await Purchases.getCustomerInfo();
    final isPremium = customerInfo.entitlements.active.containsKey(entitlementKey);
    _premiumState.value = isPremium;

    if (!isPremium) {
      // User bukan premium → boleh tampilkan ads, tapi jangan paksa paywall di sini
      AdMobManager().showInterstitialAd();
      return;
    }

    // User premium → cek jeda review (1 hari)
    final prefs = await SharedPreferences.getInstance();
    final lastReview = prefs.getInt('last_review') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - lastReview > 86400000) {
      final inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
        await prefs.setInt('last_review', now);
      }
    }
  } catch (_) {
    // Jangan paksa paywall di sini agar tidak loop saat error minor
    // Bisa tulis log/snackbar jika perlu.
  }
}

/// Meminta in-app review (dipakai saat onboarding selesai / momen lain).
Future<void> Bintang() async {
  final prefs = await SharedPreferences.getInstance();
  final lastReview = prefs.getInt('last_review') ?? 0;
  final now = DateTime.now().millisecondsSinceEpoch;

  if (now - lastReview > 86400000) {
    final inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      await inAppReview.requestReview();
      await prefs.setInt('last_review', now);
    }
  }
}
