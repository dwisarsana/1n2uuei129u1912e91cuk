// lib/main.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'src/constant.dart';
import 'src/store_config.dart';
import 'admob/adsmanager.dart';

// New App Imports
import 'ui/new_app/theme.dart';
import 'ui/new_app/splash_new.dart';
import 'ui/new_app/onboarding_new.dart';
import 'ui/new_app/studio_root.dart';

Future<void> _configureSDK() async {
  await Purchases.setLogLevel(LogLevel.debug);

  PurchasesConfiguration configuration;
  if (StoreConfig.isForAmazonAppstore()) {
    configuration = AmazonConfiguration(StoreConfig.instance.apiKey);
  } else {
    configuration = PurchasesConfiguration(StoreConfig.instance.apiKey);
  }
  configuration.entitlementVerificationMode =
      EntitlementVerificationMode.informational;

  await Purchases.configure(configuration);
  await Purchases.enableAdServicesAttributionTokenCollection();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // RevenueCat Store Config
  if (Platform.isIOS || Platform.isMacOS) {
    StoreConfig(store: Store.appStore, apiKey: appleApiKey);
  } else if (Platform.isAndroid) {
    const useAmazon = bool.fromEnvironment("amazon");
    StoreConfig(
      store: useAmazon ? Store.amazon : Store.playStore,
      apiKey: useAmazon ? amazonApiKey : googleApiKey,
    );
  }

  // AdMob
  AdMobManager().initializeAdMob();

  // RevenueCat
  await _configureSDK();

  runApp(const MidjourneyStudioApp());
}

class MidjourneyStudioApp extends StatelessWidget {
  const MidjourneyStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Midjourney Studio",
      theme: AppTheme.darkTheme,
      home: const _RootFlow(),
    );
  }
}

class _RootFlow extends StatefulWidget {
  const _RootFlow({super.key});

  @override
  State<_RootFlow> createState() => _RootFlowState();
}

enum _Stage { splash, onboarding, home }

class _RootFlowState extends State<_RootFlow> {
  _Stage _stage = _Stage.splash;

  Future<void> _decideNext() async {
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool('onboarding_done') ?? false;
    if (!mounted) return;
    setState(() => _stage = done ? _Stage.home : _Stage.onboarding);
  }

  void _finishOnboarding() async {
    // Flag is set inside OnboardingChatScreen, but we double check or just move state
    if (!mounted) return;
    setState(() => _stage = _Stage.home);
    Bintang(); // Request review
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return SplashNew(onFinish: _decideNext);
      case _Stage.onboarding:
        return OnboardingChatScreen(onFinish: _finishOnboarding);
      case _Stage.home:
        return const StudioRoot();
    }
  }
}
