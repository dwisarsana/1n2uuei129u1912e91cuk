// lib/ui/screens/more_camera_pro.dart
// Cupertino-first settings screen for AI Supercar Photo Realistic (Android)
// Premium unlocks: Generate, High Quality, All Supercar Presets

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors; // for Colors.*
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../src/constant.dart';

class MoreCameraProPage extends StatefulWidget {
  const MoreCameraProPage({super.key});

  @override
  State<MoreCameraProPage> createState() => _MoreCameraProPageState();
}

class _MoreCameraProPageState extends State<MoreCameraProPage> {
  bool isPremium = false;

  // Palette
  static const _blue = Color(0xFF0066FF);
  static const _ink = Color(0xFF16212C);
  static const _bg = Color(0xFFF7FBFF);

  // Prices (UI only; store price may vary)
  static const String _priceWeekly = "4.99";
  static const String _priceMonthly = "19.99";
  static const String _priceYearly = "59.99";

  @override
  void initState() {
    super.initState();
    _refreshPremiumStatus();
  }

  Future<void> _refreshPremiumStatus() async {
    try {
      final info = await Purchases.getCustomerInfo();
      final active = info.entitlements.all[entitlementKey]?.isActive ?? false;
      if (!mounted) return;
      setState(() => isPremium = active);
    } catch (_) {
      setState(() => isPremium = false);
    }
  }

  Future<void> _upgrade() async {
    // Show your paywall here
    presentPaywall();
  }

  Future<void> _restore() async {
    try {
      await Purchases.restorePurchases();
      await _refreshPremiumStatus();
      _showInfo("Restored", "Purchases restored successfully.");
    } catch (_) {
      presentPaywall();
    }
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showInfo("Failed", "Could not open $url");
    }
  }

  Future<void> _showInfo(String title, String message) async {
    if (!mounted) return;
    await showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Text(title, style: const TextStyle(decoration: TextDecoration.none)),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(message, style: const TextStyle(decoration: TextDecoration.none)),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text("OK", style: TextStyle(decoration: TextDecoration.none)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: _bg,
      navigationBar: CupertinoNavigationBar(
        middle: Text(
          "AI Supercar Photo Realistic",
          style: GoogleFonts.poppins(
            color: _blue,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            decoration: TextDecoration.none,
          ),
        ),
        backgroundColor: _bg.withOpacity(.9),
        border: null,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
          children: [
            // Premium section
            _sectionTitle("Premium Access"),
            _menuTile(
              icon: CupertinoIcons.star_circle_fill,
              text: isPremium ? "You're Premium" : "Upgrade to Premium",
              subtitle: isPremium
                  ? "Thanks for supporting AI Supercar Photo Realistic on Ios!"
                  : "Unlock **Generate**, **High-Quality output**, and **all Supercar presets & styles**.",
              color: _blue,
              trailing: isPremium
                  ? const Icon(CupertinoIcons.check_mark_circled_solid, color: _blue, size: 20)
                  : null,
              onTap: isPremium ? null : _upgrade,
            ),
            _menuTile(
              icon: CupertinoIcons.arrow_counterclockwise,
              text: "Restore Purchases",
              color: _blue,
              onTap: _restore,
            ),

            const SizedBox(height: 28),

            // What you get
            _sectionTitle("Included with Premium"),
            _benefitsCard(),

            const SizedBox(height: 28),

            // Subscription Info
            _sectionTitle("Subscription Information"),
            _subscriptionInfoCard(),

            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  // ===== UI helpers =====

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          color: _blue,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String text,
    String? subtitle,
    required Color color,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Container(
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE0E7EF)),
        ),
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          onPressed: onTap,
          borderRadius: BorderRadius.circular(13),
          color: CupertinoColors.white,
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: GoogleFonts.poppins(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 16.2,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          color: const Color(0x8A000000),
                          fontSize: 12.8,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              trailing ??
                  Icon(CupertinoIcons.chevron_forward, color: color.withOpacity(0.4), size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subscriptionInfoCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE0E7EF)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Plans & Pricing",
              style: GoogleFonts.poppins(
                color: _ink,
                fontWeight: FontWeight.w700,
                fontSize: 16,
                decoration: TextDecoration.none,
              )),
          const SizedBox(height: 10),
          _planRow("Weekly", "\$$_priceWeekly", "7 days"),
          const SizedBox(height: 8),
          _planRow("Monthly", "\$$_priceMonthly", "1 month"),
          const SizedBox(height: 8),
          _planRow("Yearly", "\$$_priceYearly", "12 months"),

          const SizedBox(height: 16),
          Text("Auto-Renewal & Cancellation",
              style: GoogleFonts.poppins(
                  color: _ink, fontWeight: FontWeight.w700, fontSize: 16, decoration: TextDecoration.none)),
          const SizedBox(height: 8),
          Text(
            "Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period. "
                "Your account will be charged for renewal within 24 hours prior to the end of the current period. "
                "Manage or cancel anytime in your subscription settings on this Ios device.",
            style: GoogleFonts.poppins(
              color: const Color(0x9916212C),
              fontSize: 12.5,
              height: 1.35,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: _blue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
                onPressed: () => _launchURL("https://appsdeveloper.org/privacy.html"),
                child: Text("Privacy Policy",
                    style: GoogleFonts.poppins(
                        color: _blue, fontWeight: FontWeight.w700, decoration: TextDecoration.none)),
              ),
              const SizedBox(width: 10),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: _blue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
                onPressed: () => _launchURL("https://appsdeveloper.org/terms.html"),
                child: Text("Terms & EULA",
                    style: GoogleFonts.poppins(
                        color: _blue, fontWeight: FontWeight.w700, decoration: TextDecoration.none)),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _planRow(String title, String price, String period) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E7EF)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _blue.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(CupertinoIcons.creditcard, color: _blue, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("$title • $period",
                      style: GoogleFonts.poppins(
                          color: _ink, fontWeight: FontWeight.w700, fontSize: 14.5, decoration: TextDecoration.none)),
                ],
              )),
          Text(price,
              style: GoogleFonts.poppins(
                  color: _blue, fontWeight: FontWeight.w800, fontSize: 16, decoration: TextDecoration.none)),
        ],
      ),
    );
  }

  Widget _benefitsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE0E7EF)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bullet("Generate photoreal supercar portraits (image-to-image) with our nano-banana model."),
        _bullet("Ultra-sharp, high-quality output for realistic paint, reflections, and wheels."),
        _bullet("Unlock all Supercar presets, moods, and color styles."),
        _bullet("Advanced Mode: custom prompts & fine control."),
        _bullet("Priority processing for faster results."),
        _bullet("No ads."),
      ]),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("• ", style: TextStyle(decoration: TextDecoration.none)),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              color: _ink,
              fontSize: 15.5,
              height: 1.35,
              decoration: TextDecoration.none,
            ),
          ),
        )
      ]),
    );
  }
}
