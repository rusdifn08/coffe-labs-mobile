import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../../qris_billing/presentation/screens/subscription_plan_selector_screen.dart';

/// Kartu informasi saat fitur Live Brew / Studio Meja diatur Admin untuk tier tertentu
/// (Free / Pro / Business / Admin) atau dinonaktifkan sementara oleh Admin.
class LiveBrewTierGateCard extends StatelessWidget {
  final String title;
  final String defaultDescription;
  final String requiredTierLabel;
  final String recommendedUpgradeTier;
  final bool isDisabledGlobally;
  final String? customMessage;
  final VoidCallback? onUpgradeTap;

  const LiveBrewTierGateCard({
    super.key,
    required this.title,
    required this.defaultDescription,
    required this.requiredTierLabel,
    this.recommendedUpgradeTier = 'pro',
    this.isDisabledGlobally = false,
    this.customMessage,
    this.onUpgradeTap,
  });

  @override
  Widget build(BuildContext context) {
    final msg = (customMessage ?? '').trim().isNotEmpty
        ? customMessage!.trim()
        : (isDisabledGlobally
            ? 'Fitur ini sedang dinonaktifkan sementara oleh Admin Coffee Labs.'
            : defaultDescription);

    final showUpgradeButton =
        !isDisabledGlobally && requiredTierLabel.toLowerCase() != 'admin';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderWarm),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBrown.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isDisabledGlobally
                  ? Icons.pause_circle_outline_rounded
                  : Icons.workspace_premium_rounded,
              color: const Color(0xFFB45309),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isDisabledGlobally
                  ? 'NONAKTIF OLEH ADMIN'
                  : 'AKSES MINIMAL: ${requiredTierLabel.toUpperCase()}',
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textDark,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          if (showUpgradeButton) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: onUpgradeTap ??
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SubscriptionPlanSelectorScreen(
                            initialTier: recommendedUpgradeTier,
                          ),
                        ),
                      );
                    },
                icon: const Icon(Icons.upgrade_rounded, size: 18),
                label: Text(
                  'Upgrade ke Coffee Labs $requiredTierLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
