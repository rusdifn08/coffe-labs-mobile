import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/subscription_plan.dart';
import '../../../../services/language_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/toolkit_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../creator_recipes/presentation/screens/pro_recipe_creator_studio_screen.dart';
import '../../../pro_studio/presentation/screens/pro_barista_lab_settings_screen.dart';
import '../../../pro_studio/presentation/screens/pro_profile_identity_studio_screen.dart';
import '../../../profile/widgets/subscription_checkout_sheet.dart';

class ProPlanHubScreen extends ConsumerStatefulWidget {
  const ProPlanHubScreen({super.key});

  @override
  ConsumerState<ProPlanHubScreen> createState() => _ProPlanHubScreenState();
}

class _ProPlanHubScreenState extends ConsumerState<ProPlanHubScreen> {
  bool _hasLocalProSub = false;

  @override
  void initState() {
    super.initState();
    _loadSub();
  }

  Future<void> _loadSub() async {
    try {
      final isPro = await SubscriptionService.isProOrBusiness();
      if (mounted) setState(() => _hasLocalProSub = isPro);
    } catch (_) {}
  }

  Future<void> _openStudio({
    required bool hasProAccess,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required String previewBtnKey,
    required Widget Function(bool previewOnly) builder,
  }) async {
    if (hasProAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => builder(false)),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$title (Pro & Business)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: Key(previewBtnKey),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2563EB),
                        side: const BorderSide(color: Color(0xFF2563EB)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => builder(true)),
                        );
                      },
                      child: const Text(
                        'Coba Pratinjau',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        SubscriptionCheckoutSheet.show(
                          context,
                          plan: SubscriptionPlan.pro,
                        );
                      },
                      child: const Text(
                        'Aktifkan Pro Plan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final authUser = ref.watch(authControllerProvider).value;
    final isBusinessInherited =
        (authUser?.isBusiness ?? false) || (authUser?.isAdmin ?? false);
    final isProActive =
        _hasLocalProSub || (authUser?.isPro ?? false) || isBusinessInherited;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          isEn ? 'Pro Plan Ecosystem' : 'Pengaturan Pro Plan',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isProActive
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isProActive
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFFFFB74D),
                  ),
                ),
                child: Text(
                  isBusinessInherited
                      ? 'BUSINESS INHERITED'
                      : (isProActive ? 'PRO AKTIF' : 'BARISTA PRO'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isProActive
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFE65100),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF5C3A21)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PRO CREATOR & LAB SUITE',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentGold,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            isProActive
                                ? 'Semua Kustomisasi Pro Terbuka'
                                : 'Kustom Identitas Sosial, World Recipes & Lab Pro',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isBusinessInherited
                                ? 'Akun Business Anda otomatis mewarisi 100% fitur Pro Plan.'
                                : 'Atur identitas Social Coffee, terbitkan resep ke World Recipes & kalibrasi grinder pribadi.',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                              height: 1.35,
                            ),
                          ),
                          if (!isProActive) ...[
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.accentAmber,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              onPressed: () => SubscriptionCheckoutSheet.show(
                                context,
                                plan: SubscriptionPlan.pro,
                              ),
                              icon:
                                  const Icon(Icons.auto_awesome, size: 15),
                              label: const Text(
                                'Aktifkan Pro Plan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      CupertinoIcons.rosette,
                      color: AppTheme.accentGold,
                      size: 32,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            sliver: SliverToBoxAdapter(
              child: ToolkitSectionHeader(
                icon: const Icon(Icons.auto_awesome_rounded,
                    size: 18, color: Color(0xFF1D4ED8)),
                title: 'Kustomisasi & Ekosistem Pro',
                subtitle: 'Social Identity, World Recipes Publisher & Lab Settings',
                badgeBg: const Color(0xFFEFF6FF),
                borderColor: const Color(0xFF93C5FD),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 26),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _ProHubCard(
                  key: const Key('pro_card_identity_studio'),
                  icon: Icons.verified_user_rounded,
                  iconColor: const Color(0xFF2563EB),
                  gradientColors: const [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
                  title: 'Studio Identitas & Profil Sosial',
                  subtitle:
                      'Foto profil asli ≤40KB WebP, banner profil, centang biru Sapphire & Custom Title (Barista Profesional / Hanya Tukang Kopi)',
                  badgeLabel: 'PRO & BISNIS',
                  badgeBg: const Color(0xFFEFF6FF),
                  badgeFg: const Color(0xFF1D4ED8),
                  onTap: () => _openStudio(
                    hasProAccess: isProActive,
                    title: 'Studio Identitas & Profil Sosial',
                    description:
                        'Unggah foto profil asli & banner HD (WebP ultra-compact), pasang centang Verified biru/emas, custom title bebas (maks 32 karakter), tema profil & My Gear Showcase.',
                    icon: Icons.verified_user_rounded,
                    iconColor: const Color(0xFF2563EB),
                    previewBtnKey: 'pro_preview_identity_btn',
                    builder: (preview) =>
                        ProProfileIdentityStudioScreen(previewOnly: preview),
                  ),
                ),
                const SizedBox(height: 10),
                _ProHubCard(
                  key: const Key('pro_card_world_recipes'),
                  icon: Icons.public_rounded,
                  iconColor: const Color(0xFF047857),
                  gradientColors: const [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
                  title: 'Kreator World Recipes',
                  subtitle:
                      'Buat & publikasikan resep presisi (dengan validator fisika) ke Social Coffee ▶ Seduh & Katalog Nasional + raih +15 Creator EXP',
                  badgeLabel: 'PUBLISHER',
                  badgeBg: const Color(0xFFECFDF5),
                  badgeFg: const Color(0xFF047857),
                  onTap: () => _openStudio(
                    hasProAccess: isProActive,
                    title: 'Kreator World Recipes',
                    description:
                        'Susun resep seduh multi-tahap dengan validasi rasio & kekekalan air otomatis, bagikan kartu interaktif ke Social Coffee, dan terbitkan ke katalog global World Recipes.',
                    icon: Icons.public_rounded,
                    iconColor: const Color(0xFF047857),
                    previewBtnKey: 'pro_preview_recipes_btn',
                    builder: (preview) =>
                        ProRecipeCreatorStudioScreen(previewOnly: preview),
                  ),
                ),
                const SizedBox(height: 10),
                _ProHubCard(
                  key: const Key('pro_card_barista_lab'),
                  icon: Icons.tune_rounded,
                  iconColor: AppTheme.primaryBrown,
                  gradientColors: const [Color(0xFFFAF3EC), Color(0xFFF3E7DC)],
                  title: 'Pro Barista Lab Settings',
                  subtitle:
                      'Grinder Click Translator (C40, Timemore, 1Zpresso), Physics Auto-Scaler (Hukum Darcy) & kustomisasi suara asisten Barista TTS',
                  badgeLabel: 'LAB PRESISI',
                  badgeBg: const Color(0xFFFFF8E1),
                  badgeFg: const Color(0xFF8D4E00),
                  onTap: () => _openStudio(
                    hasProAccess: isProActive,
                    title: 'Pro Barista Lab Settings',
                    description:
                        'Setel grinder pribadi untuk menerjemahkan mikron World Recipes menjadi klik akurat, aktifkan auto-scale dosis favorit dengan koreksi fisika Darcy, & atur suara asisten TTS.',
                    icon: Icons.tune_rounded,
                    iconColor: AppTheme.primaryBrown,
                    previewBtnKey: 'pro_preview_lab_btn',
                    builder: (preview) =>
                        ProBaristaLabSettingsScreen(previewOnly: preview),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProHubCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final List<Color> gradientColors;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final Color badgeBg;
  final Color badgeFg;
  final VoidCallback onTap;

  const _ProHubCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.gradientColors,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.primaryBrown.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeLabel,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
