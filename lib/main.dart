// lib/main.dart
import 'dart:io';
import 'package:bananacar/ui/splash.dart';
import 'package:bananacar/ui/welcome.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'src/constant.dart';
import 'src/store_config.dart';
import 'admob/adsmanager.dart';

import 'ui/toys_screen.dart';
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

  runApp(const AIToysApp());
}

class AIToysApp extends StatelessWidget {
  const AIToysApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFFFF6B6B),
      scaffoldBackgroundColor: const Color(0xFF0C0D0F),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white70),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "AI Toys — Action Figure",
      theme: theme,
      home: const _RootFlow(),
    );
  }
}

/// Mengatur alur: Splash -> (Onboarding sekali) -> Home (ToysScreen)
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    setState(() => _stage = _Stage.home);
    Bintang();
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return SplashScreen(onFinish: _decideNext);
      case _Stage.onboarding:
        return OnboardingChatScreen(onFinish: _finishOnboarding);
      case _Stage.home:
        return const ToysScreen();
    }
  }
}
