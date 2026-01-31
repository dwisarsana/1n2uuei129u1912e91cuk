import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../src/constant.dart';
import '../components/studio_scaffold.dart';
import '../theme.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  @override
  Widget build(BuildContext context) {
    return StudioScaffold(
      appBar: AppBar(
        title: Text(
          "Settings",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Premium Card
            ValueListenableBuilder<bool>(
              valueListenable: premiumListenable,
              builder: (context, isPremium, _) {
                return _PremiumCard(isPremium: isPremium);
              },
            ),
            const SizedBox(height: 24),

            _SectionHeader(title: "Subscription"),
            _SettingsTile(
              icon: CupertinoIcons.arrow_counterclockwise,
              title: "Restore Purchases",
              onTap: _restore,
            ),

            const SizedBox(height: 24),
            _SectionHeader(title: "About"),
            _SettingsTile(
              icon: CupertinoIcons.doc_text,
              title: "Privacy Policy",
              onTap: () => _launch("https://appsdeveloper.org/privacy.html"),
            ),
            _SettingsTile(
              icon: CupertinoIcons.doc_plaintext,
              title: "Terms of Service",
              onTap: () => _launch("https://appsdeveloper.org/terms.html"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore() async {
    final ok = await restorePurchases();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? "✅ Purchases Restored" : "❌ Restore failed or nothing to restore")),
      );
    }
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
       // ignore error
    }
  }
}

class _PremiumCard extends StatelessWidget {
  final bool isPremium;

  const _PremiumCard({required this.isPremium});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPremium
              ? [AppTheme.auroraTeal.withOpacity(0.2), AppTheme.auroraLavender.withOpacity(0.2)]
              : [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.02)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPremium ? AppTheme.accent.withOpacity(0.5) : Colors.white12,
        ),
      ),
      child: Column(
        children: [
          Icon(
            isPremium ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.star_circle_fill,
            size: 48,
            color: isPremium ? AppTheme.accent : Colors.amber,
          ),
          const SizedBox(height: 12),
          Text(
            isPremium ? "You are Premium" : "Upgrade to Pro",
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPremium
                ? "Enjoy unlimited access to all features."
                : "Unlock high-quality generation, all styles, and remove ads.",
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          if (!isPremium) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => presentPaywall(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("Get Premium", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsTile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: AppTheme.glass(radius: 12),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.textPrimary, size: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            const Icon(CupertinoIcons.chevron_right, color: Colors.white24, size: 16),
          ],
        ),
      ),
    );
  }
}
