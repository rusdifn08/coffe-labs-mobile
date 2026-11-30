import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/assets/cloud_asset_manager.dart';
import '../../../../core/entitlements/entitlement_matrix.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/pro_studio_models.dart';

class SocialIdentityAvatar extends StatelessWidget {
  final String displayName;
  final String? avatarUrl;
  final AccountTier tier;
  final double size;

  const SocialIdentityAvatar({
    super.key,
    required this.displayName,
    this.avatarUrl,
    required this.tier,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = (avatarUrl ?? '').trim();
    final hasAsset = trimmed.startsWith('assets/');
    final hasNet = trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final initial =
        displayName.trim().isNotEmpty ? displayName.trim()[0].toUpperCase() : 'B';

    final inner = Container(
      color: AppTheme.bgCream,
      alignment: Alignment.center,
      child: hasAsset
          ? Image(
              image: CloudAssetManager.imageProvider(trimmed),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Text(
                initial,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryBrown,
                ),
              ),
            )
          : (hasNet
              ? Image.network(
                  trimmed,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Text(
                    initial,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                )
              : Text(
                  initial,
                  style: TextStyle(
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w800,
                    color: tier == AccountTier.pro
                        ? const Color(0xFF1D4ED8)
                        : (tier == AccountTier.business
                            ? const Color(0xFF92400E)
                            : AppTheme.primaryBrown),
                  ),
                )),
    );

    if (tier == AccountTier.business) {
      return Container(
        key: const ValueKey('avatar_frame_business_squircle'),
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Color(0xFFD97706), Color(0xFFF59E0B), Color(0xFFFDE68A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.32),
              blurRadius: 7,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9.5),
          child: inner,
        ),
      );
    }

    if (tier == AccountTier.pro) {
      return Container(
        key: const ValueKey('avatar_frame_pro_ring'),
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFF2563EB), Color(0xFFF59E0B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ClipOval(child: inner),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(child: inner),
    );
  }
}

class SocialVerifiedBadgeIcon extends StatelessWidget {
  final AccountTier tier;
  final double size;

  const SocialVerifiedBadgeIcon({
    super.key,
    required this.tier,
    this.size = 15,
  });

  @override
  Widget build(BuildContext context) {
    if (tier == AccountTier.trial) return const SizedBox.shrink();
    if (tier == AccountTier.business) {
      return Icon(
        CupertinoIcons.checkmark_seal_fill,
        key: const ValueKey('verified_badge_business_gold'),
        size: size,
        color: const Color(0xFFD97706),
      );
    }
    return Icon(
      CupertinoIcons.checkmark_seal_fill,
      key: const ValueKey('verified_badge_pro_sapphire'),
      size: size,
      color: const Color(0xFF2563EB),
    );
  }
}

class SocialCustomTitlePill extends StatelessWidget {
  final AccountTier tier;
  final String? customTitle;
  final String titleIconKey;

  const SocialCustomTitlePill({
    super.key,
    required this.tier,
    this.customTitle,
    this.titleIconKey = 'sparkles',
  });

  @override
  Widget build(BuildContext context) {
    if (tier == AccountTier.trial) return const SizedBox.shrink();
    final title = (customTitle ?? '').trim();
    if (title.isEmpty) return const SizedBox.shrink();

    final isBiz = tier == AccountTier.business;
    final glyph = resolveTitleIconGlyph(titleIconKey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: isBiz ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isBiz
              ? const Color(0xFFF59E0B).withValues(alpha: 0.45)
              : const Color(0xFF2563EB).withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        '$glyph $title',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isBiz ? const Color(0xFF92400E) : const Color(0xFF1D4ED8),
        ),
      ),
    );
  }
}

class SocialIdentityAvatarAndBadge extends StatelessWidget {
  final String displayName;
  final String? avatarUrl;
  final AccountTier tier;
  final String? customTitle;
  final String titleIconKey;
  final double avatarSize;

  const SocialIdentityAvatarAndBadge({
    super.key,
    required this.displayName,
    this.avatarUrl,
    required this.tier,
    this.customTitle,
    this.titleIconKey = 'sparkles',
    this.avatarSize = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SocialIdentityAvatar(
          displayName: displayName,
          avatarUrl: avatarUrl,
          tier: tier,
          size: avatarSize,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  if (tier != AccountTier.trial) ...[
                    const SizedBox(width: 4),
                    SocialVerifiedBadgeIcon(tier: tier),
                  ],
                ],
              ),
              if (tier != AccountTier.trial &&
                  (customTitle ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                SocialCustomTitlePill(
                  tier: tier,
                  customTitle: customTitle,
                  titleIconKey: titleIconKey,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
