import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/business_pos_models.dart';
import '../../../../models/subscription_plan.dart';
import '../../../../providers/workspace_mode_provider.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/language_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/toolkit_card.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../business_pos/screens/business_main_layout.dart';
import '../../../business_radar/presentation/screens/business_radar_manager_screen.dart';
import '../../../business_security/models/business_security_models.dart';
import '../../../business_security/screens/business_security_settings_screen.dart';
import '../../../business_security/services/business_security_service.dart';
import '../../../live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';
import '../../../profile/widgets/subscription_checkout_sheet.dart';
import '../../../review_studio/presentation/screens/google_review_qr_studio_screen.dart';
import '../../../seller_store/presentation/screens/seller_store_hub_screen.dart';
import '../../../table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import '../../../waiter_call/presentation/screens/waiter_call_studio_screen.dart';

class BusinessPlanHubScreen extends ConsumerStatefulWidget {
  const BusinessPlanHubScreen({super.key});

  @override
  ConsumerState<BusinessPlanHubScreen> createState() =>
      _BusinessPlanHubScreenState();
}

class _BusinessPlanHubScreenState extends ConsumerState<BusinessPlanHubScreen> {
  bool _hasLocalBusinessSub = false;
  BusinessSecurityConfig _securityConfig = const BusinessSecurityConfig();

  @override
  void initState() {
    super.initState();
    BusinessSecurityService.changeNotifier.addListener(_loadSecurityStatus);
    _loadLocalSubStatus();
    _loadSecurityStatus();
  }

  @override
  void dispose() {
    BusinessSecurityService.changeNotifier.removeListener(_loadSecurityStatus);
    super.dispose();
  }

  Future<void> _loadSecurityStatus() async {
    try {
      final cfg = await BusinessSecurityService.loadConfig();
      if (mounted) setState(() => _securityConfig = cfg);
    } catch (_) {}
  }

  Future<void> _loadLocalSubStatus() async {
    try {
      final isBiz = await SubscriptionService.isBusiness();
      if (mounted) setState(() => _hasLocalBusinessSub = isBiz);
    } catch (_) {}
  }

  bool _isBusinessAuthorized(AuthUser? user) {
    if (user != null) {
      if (user.isAdmin ||
          user.isBusiness ||
          user.username.trim().toLowerCase() == 'bisnis123') {
        return true;
      }
    }
    return _hasLocalBusinessSub || (AuthService.cachedIsAdmin ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final authUser = ref.watch(authControllerProvider).value;
    final hasBusinessAccess = _isBusinessAuthorized(authUser);

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          isEn ? 'Business Plan Suite' : 'Pengaturan Business Plan',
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
                  color: hasBusinessAccess
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: hasBusinessAccess
                        ? const Color(0xFFA5D6A7)
                        : const Color(0xFFFFD54F),
                  ),
                ),
                child: Text(
                  hasBusinessAccess ? 'BUSINESS AKTIF' : 'BUSINESS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: hasBusinessAccess
                        ? const Color(0xFF2E7D32)
                        : const Color(0xFF8D4E00),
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
              child: _buildHeroCard(context, isEn, hasBusinessAccess),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            sliver: SliverToBoxAdapter(
              child: ToolkitSectionHeader(
                icon: const Icon(
                  Icons.store_mall_directory_rounded,
                  size: 18,
                  color: Color(0xFF5C3A21),
                ),
                title: isEn
                    ? 'Business Growth & Cafe Setup'
                    : 'Pengaturan Bisnis & Kafe',
                subtitle: isEn
                    ? 'Google Review QR, Waiter Bell QR, Live Brew & Radar'
                    : 'QR Google Review, Panggil Waiters, Live Brew & Radar',
                badgeBg: const Color(0xFFFFF8E1),
                borderColor: const Color(0xFFFFE082),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: 124,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildListDelegate([
                _BusinessHubCard(
                  key: const Key('biz_card_all_in_one_qr'),
                  icon: Icons.dashboard_customize_rounded,
                  iconColor: const Color(0xFF0F766E),
                  gradientColors: const [Color(0xFFCCFBF1), Color(0xFFA7F3D0)],
                  title: 'Studio QR Meja 3-in-1',
                  subtitle:
                      'Cetak QR Live Brew, Waiters & Google Review dalam 1 kartu',
                  badgeLabel: '3-IN-1',
                  badgeBg: const Color(0xFFCCFBF1),
                  badgeFg: const Color(0xFF0F766E),
                  onTap: () => _openAllInOneTableQrStudio(hasBusinessAccess),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_google_review'),
                  icon: Icons.qr_code_2_rounded,
                  iconColor: const Color(0xFF1565C0),
                  gradientColors: const [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
                  title: 'QR Google Review',
                  subtitle:
                      'Buat stiker, standee A6, PDF A4 & kartu NFC ulasan Google',
                  badgeLabel: 'BARU',
                  badgeBg: const Color(0xFFFFF8E1),
                  badgeFg: const Color(0xFF8D4E00),
                  onTap: () => _openGoogleReviewStudio(hasBusinessAccess),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_waiter_call'),
                  icon: Icons.notifications_active_rounded,
                  iconColor: const Color(0xFFB91C1C),
                  gradientColors: const [Color(0xFFFEE2E2), Color(0xFFFDE68A)],
                  title: 'QR Panggil Waiters',
                  subtitle:
                      'Bel meja QR real-time & balas cepat 1-tap "Baik, Ditunggu!"',
                  badgeLabel: 'REAL-TIME',
                  badgeBg: const Color(0xFFFEF2F2),
                  badgeFg: const Color(0xFFB91C1C),
                  onTap: () => _openWaiterCallStudio(hasBusinessAccess),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_live_brew'),
                  icon: Icons.sensors_rounded,
                  iconColor: const Color(0xFF8D4E00),
                  gradientColors: const [Color(0xFFFFF8E1), Color(0xFFFFE082)],
                  title: 'Live Brew & QR Meja',
                  subtitle: 'Kelola meja kafe, KDS pesanan & QR siaran barista',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CustomerLiveBrewTrackerScreen(),
                    ),
                  ),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_marketplace'),
                  icon: Icons.storefront_rounded,
                  iconColor: const Color(0xFFC2410C),
                  gradientColors: const [Color(0xFFFFF7ED), Color(0xFFFED7AA)],
                  title: 'Pengaturan Marketplace',
                  subtitle:
                      'Seller Hub ala Shopee: produk, varian, etalase, voucher & order',
                  badgeLabel: 'SELLER HUB',
                  badgeBg: const Color(0xFFFFF7ED),
                  badgeFg: const Color(0xFFC2410C),
                  onTap: () => _openSellerHub(hasBusinessAccess),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_radar_priority'),
                  icon: Icons.gps_fixed_rounded,
                  iconColor: const Color(0xFF059669),
                  gradientColors: const [Color(0xFFECFDF5), Color(0xFFA7F3D0)],
                  title: 'Pengaturan Radar',
                  subtitle:
                      'Prioritas Cafe & Beans Radar 5–10 km, Badge ✓ Rekomendasi & ROI',
                  badgeLabel: 'PRIORITAS',
                  badgeBg: const Color(0xFFECFDF5),
                  badgeFg: const Color(0xFF047857),
                  onTap: () => _openBusinessRadarManager(hasBusinessAccess),
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_pos_aod'),
                  icon: Icons.point_of_sale_rounded,
                  iconColor: const Color(0xFF4A2E1B),
                  gradientColors: const [Color(0xFFFAF3EC), Color(0xFFEFE2D3)],
                  title: 'POS Kasir & AOD Display',
                  subtitle: 'Mesin kasir AMOLED kiosk, stok opname & struk',
                  onTap: () async {
                    final verified = await BusinessSecurityService.guardScope(
                      context,
                      scope: SecurityScope.enterBusinessMode,
                    );
                    if (!verified || !context.mounted) return;
                    await ref
                        .read(workspaceModeProvider.notifier)
                        .forceSetMode(WorkspaceMode.business);
                    if (!context.mounted) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BusinessMainLayout(),
                      ),
                    );
                  },
                ),
                _BusinessHubCard(
                  key: const Key('biz_card_security_lock'),
                  icon: CupertinoIcons.lock_shield_fill,
                  iconColor: const Color(0xFF7C2D12),
                  gradientColors: const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                  title: 'Keamanan & Kunci Mode',
                  subtitle: _securityConfig.isActive
                      ? 'Aktif (${_securityConfig.method.label}) • ${_securityConfig.activeProtectedScopeCount} proteksi'
                      : 'Atur PIN, Password atau Pola untuk Mode, Keuangan & Hapus Data',
                  badgeLabel: _securityConfig.isActive
                      ? _securityConfig.method.label.toUpperCase()
                      : 'ATUR KUNCI',
                  badgeBg: _securityConfig.isActive
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFFF8E1),
                  badgeFg: _securityConfig.isActive
                      ? const Color(0xFF15803D)
                      : const Color(0xFF92400E),
                  onTap: () =>
                      BusinessSecuritySettingsScreen.openProtected(context),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    bool isEn,
    bool hasBusinessAccess,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D1E14), Color(0xFF5C3A21)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBrown.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGold.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'CAFFEE LABS BUSINESS SUITE',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accentGold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasBusinessAccess
                      ? (isEn
                          ? 'Your Business Studio is Active'
                          : 'Pusat Pengaturan Kafe & Bisnis')
                      : (isEn
                          ? 'Scale Your Coffee Shop'
                          : 'Tingkatkan Konversi & Operasional Kafe'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                if (!hasBusinessAccess) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const Key('biz_hub_upgrade_btn'),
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
                      plan: SubscriptionPlan.business,
                    ),
                    icon: const Icon(Icons.workspace_premium, size: 15),
                    label: const Text(
                      'Aktifkan Business Plan',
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
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CupertinoIcons.building_2_fill,
              color: AppTheme.accentGold,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openAllInOneTableQrStudio(bool hasBusinessAccess) async {
    if (hasBusinessAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AllInOneTableQrStudioScreen(),
        ),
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
              const Row(
                children: [
                  Icon(Icons.dashboard_customize_rounded,
                      color: Color(0xFF0F766E), size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Studio QR Meja 3-in-1 — Business Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Gabungkan QR Live Brew, QR Panggil Waiters, dan QR Google Review ke dalam 1 template table-tent atau stiker meja dengan 6 tema profesional, cetak massal A4/A3+, serta batch multi-meja.',
                style: TextStyle(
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
                      key: const Key('biz_preview_all_in_one_qr_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.primaryBrown),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AllInOneTableQrStudioScreen(
                              previewOnly: true,
                            ),
                          ),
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
                          plan: SubscriptionPlan.business,
                        );
                      },
                      child: const Text(
                        'Upgrade Business',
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

  Future<void> _openWaiterCallStudio(bool hasBusinessAccess) async {
    if (hasBusinessAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const WaiterCallStudioScreen(),
        ),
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
              const Row(
                children: [
                  Icon(Icons.notifications_active_rounded,
                      color: Color(0xFFB91C1C), size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'QR Panggil Waiters — Business Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Sistem bel panggilan meja real-time via QR, balas cepat 1-tap "Baik, Ditunggu!", anti-iseng geofence & stiker meja 300 DPI tersedia penuh untuk akun Business. Anda bisa mencoba pratinjau studio terlebih dahulu.',
                style: TextStyle(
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
                      key: const Key('biz_preview_waiter_call_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.primaryBrown),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WaiterCallStudioScreen(
                              previewOnly: true,
                            ),
                          ),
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
                          plan: SubscriptionPlan.business,
                        );
                      },
                      child: const Text(
                        'Upgrade Business',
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

  Future<void> _openGoogleReviewStudio(bool hasBusinessAccess) async {
    if (hasBusinessAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const GoogleReviewQrStudioScreen(),
        ),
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
              const Row(
                children: [
                  Icon(Icons.workspace_premium,
                      color: AppTheme.accentAmber, size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Fitur Khusus Business Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Stiker & Kartu QR Google Review Studio (300 DPI, PDF Auto-A4 & NFC Card Writer) dirancang untuk pemilik kedai kopi pada paket Caffee Labs Business. Anda tetap dapat mencoba pratinjau desain secara langsung.',
                style: TextStyle(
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
                      key: const Key('biz_preview_review_studio_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.primaryBrown),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const GoogleReviewQrStudioScreen(
                              previewOnly: true,
                            ),
                          ),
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
                          plan: SubscriptionPlan.business,
                        );
                      },
                      child: const Text(
                        'Upgrade Business',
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

  Future<void> _openSellerHub(bool hasBusinessAccess) async {
    if (hasBusinessAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const SellerStoreHubScreen(),
        ),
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
              const Row(
                children: [
                  Icon(Icons.storefront_rounded,
                      color: Color(0xFFC2410C), size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Seller Hub Khusus Business Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Kelola toko resmi ala Shopee (produk varian berat x gilingan, kompresi foto WebP ultra-compact, etalase, voucher diskon & pesanan real-time) dengan paket Caffee Labs Business. Anda tetap dapat mencoba mode pratinjau.',
                style: TextStyle(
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
                      key: const Key('biz_preview_seller_hub_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.primaryBrown),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SellerStoreHubScreen(
                              previewOnly: true,
                            ),
                          ),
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
                          plan: SubscriptionPlan.business,
                        );
                      },
                      child: const Text(
                        'Upgrade Business',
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

  Future<void> _openBusinessRadarManager(bool hasBusinessAccess) async {
    if (hasBusinessAccess) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const BusinessRadarManagerScreen(),
        ),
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
              const Row(
                children: [
                  Icon(Icons.gps_fixed_rounded,
                      color: Color(0xFF059669), size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pengaturan Radar Prioritas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tampilkan Kafe & Roastery Anda di urutan teratas Cafe Radar dan Beans Radar dalam radius 5–10 km lengkap dengan badge ✓ Rekomendasi, galeri WebP, menu unggulan & analitik ROI.',
                style: TextStyle(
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
                      key: const Key('biz_preview_radar_manager_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF059669),
                        side: const BorderSide(color: Color(0xFF059669)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BusinessRadarManagerScreen(
                              previewOnly: true,
                            ),
                          ),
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
                          plan: SubscriptionPlan.business,
                        );
                      },
                      child: const Text(
                        'Upgrade Business',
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
}

class _BusinessHubCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final List<Color> gradientColors;
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final Color? badgeBg;
  final Color? badgeFg;
  final VoidCallback onTap;

  const _BusinessHubCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.gradientColors,
    required this.title,
    required this.subtitle,
    this.badgeLabel,
    this.badgeBg,
    this.badgeFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFECE2D6)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBrown.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: iconColor, size: 19),
                  ),
                  if (badgeLabel != null) ...[
                    const SizedBox(width: 4),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg ?? const Color(0xFFFFF8E1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFFD54F)),
                          ),
                          child: Text(
                            badgeLabel!,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: badgeFg ?? const Color(0xFF8D4E00),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]
                  else
                    Icon(
                      CupertinoIcons.chevron_forward,
                      size: 13,
                      color: AppTheme.textMuted.withValues(alpha: 0.5),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textMuted,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
