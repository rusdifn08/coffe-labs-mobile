import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/subscription_plan.dart';
import '../../../../screens/bean_freshness_screen.dart';
import '../../../../screens/bean_recipe_recommender_screen.dart';
import '../../../../screens/dial_in_assistant_screen.dart';
import '../../../../screens/flavor_wheel_screen.dart';
import '../../../../screens/four_six_calculator_screen.dart';
import '../../../../screens/grinder_converter_screen.dart';
import '../../../../screens/smart_scale_screen.dart';
import '../../../../screens/tds_extraction_screen.dart';
import '../../../../screens/water_recipe_screen.dart';
import '../../../../services/language_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/toolkit_card.dart';
import '../../../auth/controllers/auth_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final authUser = ref.watch(authControllerProvider).value;
    final isProActive = _hasLocalProSub ||
        (authUser?.isPro ?? false) ||
        (authUser?.isBusiness ?? false) ||
        (authUser?.isAdmin ?? false);

    final proCards = [
      const ToolkitItem(
        featureKey: 'SMART_BREW_AI',
        title: 'Smart Brew AI',
        subtitle: 'Kalibrasi roastery, roast level & profil sensorik',
        iconType: 'smart_brew_ai',
        fallbackIcon: Icons.auto_awesome_rounded,
        primaryColor: AppTheme.primaryBrown,
        secondaryColor: AppTheme.accentAmber,
        gradientColors: [Color(0xFFFAF3EC), Color(0xFFF3E7DC)],
        destination: BeanRecipeRecommenderScreen(),
      ),
      const ToolkitItem(
        featureKey: 'DIAL_IN_ASSISTANT',
        title: 'Asisten Dial-In',
        subtitle: 'Solusi rasa asam, pahit & channeling presisi',
        iconType: 'dialin',
        fallbackIcon: Icons.tune_rounded,
        primaryColor: Color(0xFFC2185B),
        secondaryColor: Color(0xFFFF80AB),
        gradientColors: [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
        destination: DialInAssistantScreen(),
      ),
      const ToolkitItem(
        featureKey: 'GRINDER_MATRIX',
        title: 'Matriks Grinder',
        subtitle: 'Konversi klik 102 grinder (C40, 1Zpresso, Ode)',
        iconType: 'grinder',
        fallbackIcon: Icons.grain_rounded,
        primaryColor: Color(0xFF4527A0),
        secondaryColor: Color(0xFFB39DDB),
        gradientColors: [Color(0xFFEDE7F6), Color(0xFFD1C4E9)],
        destination: GrinderConverterScreen(),
      ),
      const ToolkitItem(
        featureKey: 'FOUR_SIX_CALC',
        title: 'Kalkulator 4:6 Kasuya',
        subtitle: 'Atur keseimbangan sweet/acid & kekuatan body',
        iconType: 'foursix',
        fallbackIcon: Icons.calculate_rounded,
        primaryColor: Color(0xFFE65100),
        secondaryColor: Color(0xFFFFB74D),
        gradientColors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        destination: FourSixCalculatorScreen(),
      ),
      const ToolkitItem(
        featureKey: 'TDS_EXTRACTION',
        title: 'Ekstraksi & TDS SCA',
        subtitle: 'Kalkulator Extraction Yield (%) & Golden Cup',
        iconType: 'tds',
        fallbackIcon: Icons.science_rounded,
        primaryColor: Color(0xFF2E7D32),
        secondaryColor: Color(0xFFA5D6A7),
        gradientColors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
        destination: TdsExtractionScreen(),
      ),
      const ToolkitItem(
        featureKey: 'WATER_CHEMISTRY',
        title: 'Kimia Air Seduh',
        subtitle: 'Resep mineral air GH/KH standar SCA & Scott Rao',
        iconType: 'water',
        fallbackIcon: CupertinoIcons.drop_fill,
        primaryColor: Color(0xFF00838F),
        secondaryColor: Color(0xFF80DEEA),
        gradientColors: [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
        destination: WaterRecipeScreen(),
      ),
      const ToolkitItem(
        featureKey: 'BEAN_FRESHNESS',
        title: 'Kesegaran Biji',
        subtitle: 'Kurva degassing CO2 & puncak ekstraksi ideal',
        iconType: 'freshness',
        fallbackIcon: Icons.show_chart_rounded,
        primaryColor: Color(0xFFD84315),
        secondaryColor: Color(0xFFFFAB91),
        gradientColors: [Color(0xFFFBE9E7), Color(0xFFFFCCBC)],
        destination: BeanFreshnessScreen(),
      ),
      const ToolkitItem(
        featureKey: 'SMART_SCALE',
        title: 'Smart Scale Brew',
        subtitle: 'Integrasi timbangan Bluetooth & live flow-rate',
        iconType: 'scale',
        fallbackIcon: Icons.scale_rounded,
        primaryColor: Color(0xFF00796B),
        secondaryColor: Color(0xFF80CBC4),
        gradientColors: [Color(0xFFE0F2F1), Color(0xFFB2DFDB)],
        destination: SmartScaleScreen(),
      ),
      const ToolkitItem(
        featureKey: 'CUPPING_FLAVOR',
        title: 'Cupping Flavour',
        subtitle: 'Roda rasa SCA & pencatatan profil sensorik',
        iconType: 'cupping',
        fallbackIcon: Icons.donut_large_rounded,
        primaryColor: Color(0xFFF57C00),
        secondaryColor: Color(0xFFFFCC80),
        gradientColors: [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
        destination: FlavorWheelScreen(),
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          isEn ? 'Pro Plan Suite' : 'Pengaturan Pro Plan',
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
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isProActive
                        ? const Color(0xFFA5D6A7)
                        : const Color(0xFFFFB74D),
                  ),
                ),
                child: Text(
                  isProActive ? 'PRO AKTIF' : 'BARISTA PRO',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isProActive
                        ? const Color(0xFF2E7D32)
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
                    colors: [Color(0xFF5C3A21), Color(0xFF8D4E00)],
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
                            'BARISTA PRO CALIBRATION SUITE',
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
                                ? 'Semua Alat Kalibrasi Pro Terbuka'
                                : 'Peralatan Kalibrasi Barista Profesional',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (!isProActive) ...[
                            const SizedBox(height: 8),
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
                icon: const Icon(Icons.tune_rounded,
                    size: 18, color: Color(0xFF5C3A21)),
                title: 'Modul & Pengaturan Pro',
                subtitle: 'Smart Brew, Grinder Matrix, Air SCA & Sensorik',
                badgeBg: const Color(0xFFFFF3E0),
                borderColor: const Color(0xFFFFB74D),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: 106,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => RepaintBoundary(
                  child: ToolkitCard(tool: proCards[index]),
                ),
                childCount: proCards.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
