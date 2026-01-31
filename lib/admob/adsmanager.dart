import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdMobManager {
  static final AdMobManager _instance = AdMobManager._internal();

  AdMobManager._internal();

  factory AdMobManager() {
    return _instance;
  }

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardAd;
  AppOpenAd? _appOpenAd;

  String _interstitialAdUnitId1 = '';
  String _interstitialAdUnitId2 = '';
  String _rewardAdUnitId1 = '';
  String _rewardAdUnitId2 = '';
  String _appOpenAdUnitId1 = '';
  String _appOpenAdUnitId2 = '';

  Future<void> initializeAdMob() async {
    await MobileAds.instance.initialize();
    await _loadAdUnitsFromJson();
    loadInterstitialAd();
    loadRewardAd();
    loadAppOpenAd();
  }

  Future<void> _loadAdUnitsFromJson() async {
    try {
      final response = await http.get(Uri.parse('https://dailyapp.site/ios/bananacar.json'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _interstitialAdUnitId1 = data['interstitialAdUnitId1'] ?? '';
        _interstitialAdUnitId2 = data['interstitialAdUnitId2'] ?? '';
        _rewardAdUnitId1 = data['rewardAdUnitId1'] ?? '';
        _rewardAdUnitId2 = data['rewardAdUnitId2'] ?? '';
        _appOpenAdUnitId1 = data['appOpenAdUnitId1'] ?? '';
        _appOpenAdUnitId2 = data['appOpenAdUnitId2'] ?? '';
      } else {
        print('Failed to load ad unit IDs from JSON.');
      }
    } catch (e) {
      print('Error loading ad unit IDs: $e');
    }
  }

  void loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId1,
      request: AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (LoadAdError error) {
          // Jika gagal, coba dengan adUnitId2
          InterstitialAd.load(
            adUnitId: _interstitialAdUnitId2,
            request: AdRequest(),
            adLoadCallback: InterstitialAdLoadCallback(
              onAdLoaded: (InterstitialAd ad) {
                _interstitialAd = ad;
              },
              onAdFailedToLoad: (LoadAdError error) {
                print('Failed to load interstitial ad.');
              },
            ),
          );
        },
      ),
    );
  }

  void showInterstitialAd() {
    _interstitialAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        ad.dispose();
        loadInterstitialAd(); // Reload the ad after it's dismissed
      },
    );
    _interstitialAd?.show();
  }

  void loadRewardAd() {
    RewardedAd.load(
      adUnitId: _rewardAdUnitId1,
      request: AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          _rewardAd = ad;
        },
        onAdFailedToLoad: (LoadAdError error) {
          // Jika gagal, coba dengan adUnitId2
          RewardedAd.load(
            adUnitId: _rewardAdUnitId2,
            request: AdRequest(),
            rewardedAdLoadCallback: RewardedAdLoadCallback(
              onAdLoaded: (RewardedAd ad) {
                _rewardAd = ad;
              },
              onAdFailedToLoad: (LoadAdError error) {
                print('Failed to load rewarded ad.');
              },
            ),
          );
        },
      ),
    );
  }

  void showRewardAd() {
    _rewardAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        ad.dispose();
        loadRewardAd(); // Reload the ad after it's dismissed
      },
    );
    _rewardAd?.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        print('User earned reward: ${reward.amount}');
      },
    );
  }

  void loadAppOpenAd() {
    AppOpenAd.load(
      adUnitId: _appOpenAdUnitId1,
      request: AdRequest(),

      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (AppOpenAd ad) {
          _appOpenAd = ad;
        },
        onAdFailedToLoad: (LoadAdError error) {
          // Jika gagal, coba dengan adUnitId2
          AppOpenAd.load(
            adUnitId: _appOpenAdUnitId2,
            request: AdRequest(),

            adLoadCallback: AppOpenAdLoadCallback(
              onAdLoaded: (AppOpenAd ad) {
                _appOpenAd = ad;
              },
              onAdFailedToLoad: (LoadAdError error) {
                print('Failed to load app open ad.');
              },
            ),
          );
        },
      ),
    );
  }

  void showAppOpenAd() {
    _appOpenAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (AppOpenAd ad) {
        ad.dispose();
        loadAppOpenAd(); // Reload the ad after it's dismissed
      },
    );
    _appOpenAd?.show();
  }

  void dispose() {
    _interstitialAd?.dispose();
    _rewardAd?.dispose();
    _appOpenAd?.dispose();
  }
}
