import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

class CommandBar extends StatelessWidget {
  final String? prompt;
  final String? styleName;
  final bool isBusy;
  final VoidCallback onEditPrompt;
  final VoidCallback onSelectStyle;
  final VoidCallback onGenerate;

  const CommandBar({
    super.key,
    this.prompt,
    this.styleName,
    required this.isBusy,
    required this.onEditPrompt,
    required this.onSelectStyle,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface.withOpacity(0.95),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Status/Chips
            Row(
              children: [
                Expanded(
                  child: _chip(
                    icon: CupertinoIcons.text_quote,
                    label: (prompt != null && prompt!.isNotEmpty)
                        ? prompt!
                        : "Describe image...",
                    isActive: prompt != null && prompt!.isNotEmpty,
                    onTap: onEditPrompt,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _chip(
                    icon: CupertinoIcons.sparkles,
                    label: styleName ?? "Select Style",
                    isActive: styleName != null,
                    onTap: onSelectStyle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Generate Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isBusy ? null : onGenerate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.textPrimary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: isBusy
                    ? const CupertinoActivityIndicator()
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_awesome_rounded),
                          SizedBox(width: 8),
                          Text(
                            "Generate",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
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

  Widget _chip({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.accent.withOpacity(0.15)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? AppTheme.accent.withOpacity(0.5)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isActive ? AppTheme.accent : AppTheme.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isActive ? AppTheme.textPrimary : AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
