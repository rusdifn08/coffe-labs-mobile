import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../services/subscription_service.dart';
import '../services/trial_service.dart';
import '../theme/app_theme.dart';
import '../widgets/toolkit_card.dart';
import '../widgets/toolkit_section_svg_icons.dart';
import 'bean_freshness_screen.dart';
import '../features/beans_radar/models/beans_radar_models.dart';
import 'bean_radar_screen.dart';
import 'bean_recipe_recommender_screen.dart';
import 'brew_journal_screen.dart';
import 'coffee_roastery_screen.dart';
import 'dial_in_assistant_screen.dart';
import 'favorites_screen.dart';
import 'flavor_wheel_screen.dart';
import 'four_six_calculator_screen.dart';
import 'grinder_converter_screen.dart';
import 'marketplace_screen.dart';
import 'smart_scale_screen.dart';
import 'social_coffee_screen.dart';
import 'tds_extraction_screen.dart';
import 'water_recipe_screen.dart';
import '../features/annotation_studio/presentation/studio_ai_hub_screen.dart';
import '../features/barista_toolkit/layout/controllers/toolkit_layout_controller.dart';
import '../features/barista_toolkit/layout/domain/toolkit_layout_models.dart';
import '../features/barista_toolkit/layout/presentation/screens/toolkit_layout_settings_screen.dart';
import '../features/barista_toolkit/layout/presentation/toolkit_catalog_snapshot.dart';
import '../features/barista_toolkit/presentation/brew_doctor/brew_doctor_compass_screen.dart';
import '../features/barista_toolkit/presentation/ebook_reader/ebook_library_screen.dart';
import '../features/game_brew/presentation/screens/game_brew_dual_hub_screen.dart';
import '../features/barista_toolkit/presentation/lms_academy/barista_lms_courses_screen.dart';
import '../features/live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';
import '../features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import '../features/plan_hub/presentation/screens/pro_plan_hub_screen.dart';

class ToolkitScreen extends StatefulWidget {
  const ToolkitScreen({super.key});

  @override
  State<ToolkitScreen> createState() => _ToolkitScreenState();
}

class _ToolkitScreenState extends State<ToolkitScreen> {
  bool _hasLocalProSub = false;
  AuthUser? _currentUser;

  @override
  void initState() {
    super.initState();
    LanguageService.changeNotifier.addListener(_onLanguageChange);
    TrialService.changeNotifier.addListener(_checkTrialStatus);
    AuthService.changeNotifier.addListener(_checkTrialStatus);
    SubscriptionService.changeNotifier.addListener(_checkTrialStatus);
    _checkTrialStatus();
  }

  @override
  void dispose() {
    LanguageService.changeNotifier.removeListener(_onLanguageChange);
    TrialService.changeNotifier.removeListener(_checkTrialStatus);
    AuthService.changeNotifier.removeListener(_checkTrialStatus);
    SubscriptionService.changeNotifier.removeListener(_checkTrialStatus);
    super.dispose();
  }

  Future<void> _checkTrialStatus() async {
    await TrialService.getPolicy();
    final user = await AuthService.getCurrentUser();
    final localSub = await SubscriptionService.isProOrBusiness();
    if (mounted) {
      setState(() {
        _currentUser = user;
        _hasLocalProSub = localSub;
      });
    }
  }

  void _onLanguageChange() {
    if (mounted) setState(() {});
  }

  Map<String, ToolkitItem> _buildItemRegistry({
    required bool isEn,
    required bool lockCloud,
    required bool lockAiScanner,
    required bool lockAcademy,
  }) {
    final items = <ToolkitItem>[
      // 0. Pro & Business Plan Suite
      ToolkitItem(
        featureKey: 'PRO_PLAN_HUB',
        title: 'Pro Plan',
        subtitle: isEn
            ? 'Custom Social Identity, World Recipes & Lab'
            : 'Custom Identitas, World Recipes & Lab Pro',
        iconType: 'pro_plan',
        fallbackIcon: CupertinoIcons.rosette,
        primaryColor: const Color(0xFF8D4E00),
        secondaryColor: const Color(0xFFECA400),
        gradientColors: const [Color(0xFFFFF8E1), Color(0xFFFFE082)],
        destination: const ProPlanHubScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'BUSINESS_PLAN_HUB',
        title: 'Business Plan',
        subtitle: isEn
            ? 'Google Review QR, Marketplace, Radar & POS'
            : 'Google Review QR, Marketplace, Radar & POS',
        iconType: 'business_plan',
        fallbackIcon: CupertinoIcons.building_2_fill,
        primaryColor: const Color(0xFF5C3A21),
        secondaryColor: const Color(0xFFD4AF37),
        gradientColors: const [Color(0xFFEFEBE9), Color(0xFFD7CCC8)],
        destination: const BusinessPlanHubScreen(),
        isLocked: false,
      ),

      // 1. Lab Ekstraksi & AI
      ToolkitItem(
        featureKey: 'SMART_BREW_AI',
        title: isEn ? 'Smart Brew Dial-In' : 'Smart Brew AI',
        subtitle: isEn
            ? 'Roast, process & cup prediction'
            : 'Kalkulator Smart Brew & profil rasa',
        iconType: 'smart_brew_ai',
        fallbackIcon: Icons.auto_awesome_rounded,
        primaryColor: AppTheme.primaryBrown,
        secondaryColor: AppTheme.accentAmber,
        gradientColors: const [Color(0xFFFAF3EC), Color(0xFFF3E7DC)],
        destination: const BeanRecipeRecommenderScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'AI_BEAN_SCANNER',
        title: isEn ? 'AI Bean Studio' : 'Studio AI',
        subtitle: isEn
            ? 'Train custom coffee bag models'
            : 'Latih AI kenali kemasan kopi baru',
        iconType: 'studio_ai',
        fallbackIcon: CupertinoIcons.camera_viewfinder,
        primaryColor: const Color(0xFFD4AF37),
        secondaryColor: const Color(0xFF5C3A21),
        gradientColors: const [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
        destination: const StudioAiHubScreen(),
        isLocked: lockAiScanner,
      ),
      ToolkitItem(
        featureKey: 'DIAL_IN_ASSISTANT',
        title: isEn ? 'Dial-In Assistant' : 'Asisten Dial-In',
        subtitle: isEn
            ? 'Fix sour, bitter & channeling'
            : 'Solusi asam, pahit & channeling',
        iconType: 'dialin',
        fallbackIcon: Icons.tune_rounded,
        primaryColor: const Color(0xFFC2185B),
        secondaryColor: const Color(0xFFFF80AB),
        gradientColors: const [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
        destination: const DialInAssistantScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'GRINDER_MATRIX',
        title: isEn ? 'Grinder Click Matrix' : 'Matriks Grinder',
        subtitle: isEn
            ? 'C40, 1Zpresso, Timemore, Ode'
            : 'Konversi klik C40, 1Zpresso, Ode',
        iconType: 'grinder',
        fallbackIcon: Icons.grain_rounded,
        primaryColor: const Color(0xFF4527A0),
        secondaryColor: const Color(0xFFB39DDB),
        gradientColors: const [Color(0xFFEDE7F6), Color(0xFFD1C4E9)],
        destination: const GrinderConverterScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'FOUR_SIX_CALC',
        title: isEn ? '4:6 Method Calc' : 'Kalkulator 4:6',
        subtitle: isEn
            ? 'Kasuya 4:6 sweet/acid & body'
            : 'Metode Kasuya 40% rasa & 60% body',
        iconType: 'foursix',
        fallbackIcon: Icons.calculate_rounded,
        primaryColor: const Color(0xFFE65100),
        secondaryColor: const Color(0xFFFFB74D),
        gradientColors: const [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        destination: const FourSixCalculatorScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'TDS_EXTRACTION',
        title: isEn ? 'SCA TDS & Extraction' : 'Ekstraksi & TDS',
        subtitle: isEn
            ? 'Extraction yield % & Golden Cup'
            : 'Kalkulator EY (%) & Golden Cup SCA',
        iconType: 'tds',
        fallbackIcon: Icons.science_rounded,
        primaryColor: const Color(0xFF2E7D32),
        secondaryColor: const Color(0xFFA5D6A7),
        gradientColors: const [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
        destination: const TdsExtractionScreen(),
        isLocked: false,
      ),

      // 2. Coffee Science & Beans
      ToolkitItem(
        featureKey: 'WATER_CHEMISTRY',
        title: isEn ? 'Water Chemistry' : 'Kimia Air Seduh',
        subtitle: isEn
            ? 'SCA, Rao & Lotus drops recipe'
            : 'Resep mineral air SCA & Lotus',
        iconType: 'water',
        fallbackIcon: CupertinoIcons.drop_fill,
        primaryColor: const Color(0xFF00838F),
        secondaryColor: const Color(0xFF80DEEA),
        gradientColors: const [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
        destination: const WaterRecipeScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'BEAN_FRESHNESS',
        title: isEn ? 'Bean Freshness' : 'Kesegaran Biji',
        subtitle: isEn
            ? 'CO2 degassing & peak flavor'
            : 'Kurva degassing & puncak rasa',
        iconType: 'freshness',
        fallbackIcon: Icons.show_chart_rounded,
        primaryColor: const Color(0xFFD84315),
        secondaryColor: const Color(0xFFFFAB91),
        gradientColors: const [Color(0xFFFBE9E7), Color(0xFFFFCCBC)],
        destination: const BeanFreshnessScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'SMART_SCALE',
        title: isEn ? 'Smart Scale' : 'Smart Scale Brew',
        subtitle: isEn
            ? 'Bluetooth scale & live flow rate'
            : 'Timbangan Bluetooth & flow-rate',
        iconType: 'scale',
        fallbackIcon: Icons.scale_rounded,
        primaryColor: const Color(0xFF00796B),
        secondaryColor: const Color(0xFF80CBC4),
        gradientColors: const [Color(0xFFE0F2F1), Color(0xFFB2DFDB)],
        destination: const SmartScaleScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'CUPPING_FLAVOR',
        title: isEn ? 'Cupping Flavor' : 'Cupping Flavour',
        subtitle: isEn
            ? 'SCA flavor wheel & sensory notes'
            : 'Roda rasa SCA & profil sensorik',
        iconType: 'cupping',
        fallbackIcon: Icons.donut_large_rounded,
        primaryColor: const Color(0xFFF57C00),
        secondaryColor: const Color(0xFFFFCC80),
        gradientColors: const [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
        destination: const FlavorWheelScreen(),
        isLocked: false,
      ),

      // 3. Ecosystem & Community (Cloud / Backend Database)
      ToolkitItem(
        featureKey: 'MARKETPLACE_KOPI',
        title: isEn ? 'Marketplace' : 'Marketplace Kopi',
        subtitle: isEn
            ? 'Shop specialty coffee beans & checkout'
            : 'Belanja biji kopi specialty & checkout',
        iconType: 'marketplace',
        fallbackIcon: Icons.storefront_rounded,
        primaryColor: const Color(0xFF8D4925),
        secondaryColor: const Color(0xFFD7A86E),
        gradientColors: const [Color(0xFFEFEBE9), Color(0xFFD7CCC8)],
        destination: const MarketplaceScreen(),
        isLocked: lockCloud,
      ),
      ToolkitItem(
        featureKey: 'COFFEE_ROASTERY',
        title: 'Coffee Roastery',
        subtitle: isEn
            ? 'Roastery directory, lineups & Business Studio'
            : 'Direktori roastery, lineup & Studio Bisnis',
        iconType: 'roastery',
        fallbackIcon: Icons.local_fire_department_rounded,
        primaryColor: const Color(0xFF5D4037),
        secondaryColor: const Color(0xFFBCAAA4),
        gradientColors: const [Color(0xFFEFEBE9), Color(0xFFD7CCC8)],
        destination: const CoffeeRoasteryScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'BEANS_RADAR',
        title: 'Beans Radar',
        subtitle: isEn
            ? 'Roasteries & specialty bean sellers'
            : 'Roastery & kafe penjual biji kopi',
        iconType: 'radar',
        fallbackIcon: Icons.radar_rounded,
        primaryColor: const Color(0xFF1565C0),
        secondaryColor: const Color(0xFF90CAF9),
        gradientColors: const [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
        destination: const BeanRadarScreen(initialMode: RadarAppMode.beans),
        isLocked: lockCloud,
      ),
      ToolkitItem(
        featureKey: 'CAFE_RADAR',
        title: 'Cafe Radar',
        subtitle: isEn
            ? 'Explore cafes, coffee shops & slow bars'
            : 'Jelajahi cafe, resto & tempat ngopi',
        iconType: 'cafe_radar',
        fallbackIcon: Icons.local_cafe_rounded,
        primaryColor: const Color(0xFF0F766E),
        secondaryColor: const Color(0xFF5EEAD4),
        gradientColors: const [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
        destination: const BeanRadarScreen(initialMode: RadarAppMode.cafe),
        isLocked: lockCloud,
      ),
      ToolkitItem(
        featureKey: 'JURNAL_BREW',
        title: isEn ? 'Brew Journal' : 'Jurnal Brew',
        subtitle: isEn
            ? 'Extraction logs & sensory ratings'
            : 'Catatan ekstraksi & log seduh',
        iconType: 'journal',
        fallbackIcon: Icons.menu_book_rounded,
        primaryColor: const Color(0xFF303F9F),
        secondaryColor: const Color(0xFF9FA8DA),
        gradientColors: const [Color(0xFFE8EAF6), Color(0xFFC5CAE9)],
        destination: const BrewJournalScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'SOCIAL_COFFEE',
        title: 'Social Coffee',
        subtitle: isEn
            ? 'Barista community & recipe sharing'
            : 'Komunitas barista & diskusi resep',
        iconType: 'social',
        fallbackIcon: CupertinoIcons.chat_bubble_2_fill,
        primaryColor: const Color(0xFFAD1457),
        secondaryColor: const Color(0xFFF48FB1),
        gradientColors: const [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
        destination: const SocialCoffeeScreen(),
        isLocked: lockCloud,
      ),
      ToolkitItem(
        featureKey: 'FAVORITE_RECIPES',
        title: isEn ? 'Favorites' : 'Favorite',
        subtitle: isEn
            ? 'Saved champion recipes collection'
            : 'Koleksi resep seduh favorit Anda',
        iconType: 'favorite',
        fallbackIcon: CupertinoIcons.heart_fill,
        primaryColor: const Color(0xFFD32F2F),
        secondaryColor: const Color(0xFFFF8A80),
        gradientColors: const [Color(0xFFFFEBEE), Color(0xFFFFCDD2)],
        destination: const FavoritesScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'LIVE_BREW_QR',
        title: 'Live Brew QR',
        subtitle: isEn
            ? 'Track live barista pour & cheers'
            : 'Lacak seduhan barista live via QR',
        iconType: 'live_brew',
        fallbackIcon: Icons.qr_code_2_rounded,
        primaryColor: const Color(0xFF8D4E00),
        secondaryColor: const Color(0xFFECA400),
        gradientColors: const [Color(0xFFFFF8E1), Color(0xFFFFE082)],
        destination: const CustomerLiveBrewTrackerScreen(),
        isLocked: lockCloud,
      ),

      // 4. Learning Brew
      ToolkitItem(
        featureKey: 'GAME_BREW_3D',
        title: isEn ? 'Game Brew Studio' : 'Game Brew 3D',
        subtitle: 'Manual Brew 3D & Latte Art CFD',
        iconType: 'game_brew',
        fallbackIcon: Icons.videogame_asset_rounded,
        primaryColor: const Color(0xFF7B3F00),
        secondaryColor: const Color(0xFFFFB74D),
        gradientColors: const [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        destination: const GameBrewDualHubScreen(),
        isLocked: false,
      ),
      ToolkitItem(
        featureKey: 'EBOOK_DRM_LIBRARY',
        title: isEn ? 'Coffee E-Book Library' : 'Pustaka E-Book Kopi',
        subtitle: isEn
            ? '12 full-length PDF & EPUB3 books'
            : '12 buku kopi asli PDF & EPUB3',
        iconType: 'ebook_drm',
        fallbackIcon: CupertinoIcons.book_circle_fill,
        primaryColor: const Color(0xFF4E342E),
        secondaryColor: const Color(0xFFD7CCC8),
        gradientColors: const [Color(0xFFEFEBE9), Color(0xFFD7CCC8)],
        destination: const EbookLibraryScreen(),
        isLocked: lockAcademy,
      ),
      ToolkitItem(
        featureKey: 'LMS_EBOOK_ACADEMY',
        title: isEn ? 'Barista LMS Academy' : 'Akademi Barista LMS',
        subtitle: isEn
            ? 'HD video courses, labs & quizzes'
            : 'Kursus video HD, lab & kuis',
        iconType: 'lms_academy',
        fallbackIcon: Icons.school_rounded,
        primaryColor: const Color(0xFF0369A1),
        secondaryColor: const Color(0xFF7DD3FC),
        gradientColors: const [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
        destination: const BaristaLmsCoursesScreen(),
        isLocked: lockAcademy,
      ),
      ToolkitItem(
        featureKey: 'BREW_DOCTOR',
        title: isEn ? 'Brew Doctor & Compass' : 'Brew Doctor & Kompas',
        subtitle: isEn
            ? 'Fix sour, bitter & SCA plot'
            : 'Diagnosa asam, pahit & kompas SCA',
        iconType: 'brew_doctor',
        fallbackIcon: Icons.medical_services_rounded,
        primaryColor: const Color(0xFF2E7D32),
        secondaryColor: const Color(0xFFA5D6A7),
        gradientColors: const [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
        destination: const BrewDoctorCompassScreen(),
        isLocked: false,
      ),
    ];

    return {
      for (final item in items)
        if (item.featureKey != null) item.featureKey!: item,
    };
  }

  Map<String, ToolkitSectionMeta> _buildSectionMetaMap(bool isEn) {
    return {
      ToolkitSectionIds.proBusinessSuite: ToolkitSectionMeta(
        sectionId: ToolkitSectionIds.proBusinessSuite,
        title: 'Pro & Business',
        subtitle: isEn
            ? 'Pro Plan settings & Business Cafe growth suite'
            : 'Pengaturan Pro Plan & paket Business kafe',
        icon: const Icon(
          Icons.workspace_premium_rounded,
          size: 19,
          color: Color(0xFF8D4E00),
        ),
        badgeBg: const Color(0xFFFFF8E1),
        borderColor: const Color(0xFFFFD54F),
        trailingBuilder: (_, _) => _SectionBadgePill(
          label: 'PLAN SUITE',
          bg: const Color(0xFFFFF8E1),
          border: const Color(0xFFFFD54F),
          textColor: const Color(0xFF8D4E00),
        ),
      ),
      ToolkitSectionIds.learningBrew: ToolkitSectionMeta(
        sectionId: ToolkitSectionIds.learningBrew,
        title: 'Learning Brew',
        subtitle: isEn
            ? 'Game V60, DRM e-books, HLS LMS & Brew Doctor'
            : 'Game V60, E-Book DRM, Video LMS & Brew Doctor',
        icon: const Icon(
          Icons.auto_stories_rounded,
          size: 19,
          color: Color(0xFF5C3A21),
        ),
        badgeBg: const Color(0xFFFFF8E1),
        borderColor: const Color(0xFFFFE082),
        trailingBuilder: (visibleCount, _) => _SectionBadgePill(
          label: '$visibleCount MODUL',
          bg: const Color(0xFFFFF8E1),
          border: const Color(0xFFFFD54F),
          textColor: const Color(0xFF8D4E00),
        ),
      ),
      ToolkitSectionIds.ecosystem: ToolkitSectionMeta(
        sectionId: ToolkitSectionIds.ecosystem,
        title: isEn ? 'Ecosystem & Community' : 'Ekosistem & Komunitas',
        subtitle: isEn
            ? 'Cloud: Marketplace, radar & social'
            : 'Cloud Server: Marketplace, radar & komunitas',
        icon: const EcosystemSectionIcon(size: 20),
        badgeBg: const Color(0xFFEFEBE9),
        borderColor: const Color(0xFFD7CCC8),
        trailingBuilder: (_, isCloudLocked) => isCloudLocked
            ? const _ProSectionBadge()
            : _SectionBadgePill(
                label: isEn ? 'CLOUD ACTIVE' : 'CLOUD AKTIF',
                bg: const Color(0xFFE8F5E9),
                border: const Color(0xFFA5D6A7),
                textColor: const Color(0xFF2E7D32),
              ),
      ),
      ToolkitSectionIds.extractionAi: ToolkitSectionMeta(
        sectionId: ToolkitSectionIds.extractionAi,
        title: isEn ? 'Extraction & AI Lab' : 'Lab Ekstraksi & AI',
        subtitle: isEn
            ? 'Offline calculators, clicks & yield'
            : 'Kalkulator offline, kalibrasi rasa & yield',
        icon: const LabSectionIcon(size: 20),
        badgeBg: const Color(0xFFFCE4EC),
        borderColor: const Color(0xFFF8BBD0),
        trailingBuilder: (_, _) => _SectionBadgePill(
          label: isEn ? 'FREE OFFLINE' : 'OFFLINE GRATIS',
          bg: const Color(0xFFE8F5E9),
          border: const Color(0xFFA5D6A7),
          textColor: const Color(0xFF2E7D32),
        ),
      ),
      ToolkitSectionIds.coffeeScience: ToolkitSectionMeta(
        sectionId: ToolkitSectionIds.coffeeScience,
        title: isEn ? 'Coffee Science & Freshness' : 'Sains Kopi & Kesegaran',
        subtitle: isEn
            ? 'Water minerals & degassing'
            : 'Mineral air, degassing & sensorik',
        icon: const ScienceSectionIcon(size: 20),
        badgeBg: const Color(0xFFE0F7FA),
        borderColor: const Color(0xFFB2EBF2),
        trailingBuilder: (_, _) => _SectionBadgePill(
          label: isEn ? 'FREE OFFLINE' : 'OFFLINE GRATIS',
          bg: const Color(0xFFE8F5E9),
          border: const Color(0xFFA5D6A7),
          textColor: const Color(0xFF2E7D32),
        ),
      ),
    };
  }

  ToolkitCatalogSnapshot _buildCatalogSnapshot({
    required bool isEn,
    required Map<String, ToolkitSectionMeta> sectionsById,
    required Map<String, ToolkitItem> itemByKey,
  }) {
    final toolsByKey = <String, ToolkitToolMeta>{
      for (final entry in itemByKey.entries)
        entry.key: ToolkitToolMeta(
          featureKey: entry.key,
          title: entry.value.title,
          subtitle: entry.value.subtitle,
          iconType: entry.value.iconType,
          fallbackIcon: entry.value.fallbackIcon,
          primaryColor: entry.value.primaryColor,
          secondaryColor: entry.value.secondaryColor,
          gradientColors: entry.value.gradientColors,
        ),
    };
    return ToolkitCatalogSnapshot(
      sectionsById: sectionsById,
      toolsByKey: toolsByKey,
      isEn: isEn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final isFreeOrTrial = !TrialService.isPaidProOrBusinessSync(
      user: _currentUser,
      localSubActive: _hasLocalProSub,
    );
    final lockCloud = TrialService.isToolkitItemLocked(
      isTrial: isFreeOrTrial,
      sectionId: 'cloud_sync',
      user: _currentUser,
      localSubActive: _hasLocalProSub,
    );
    final lockAiScanner = TrialService.isToolkitItemLocked(
      isTrial: isFreeOrTrial,
      sectionId: 'ai_scanner',
      user: _currentUser,
      localSubActive: _hasLocalProSub,
    );
    final lockAcademy = TrialService.isToolkitItemLocked(
      isTrial: isFreeOrTrial,
      sectionId: 'lms_academy',
      user: _currentUser,
      localSubActive: _hasLocalProSub,
    );

    final itemByKey = _buildItemRegistry(
      isEn: isEn,
      lockCloud: lockCloud,
      lockAiScanner: lockAiScanner,
      lockAcademy: lockAcademy,
    );
    final sectionMetaById = _buildSectionMetaMap(isEn);
    final catalogSnapshot = _buildCatalogSnapshot(
      isEn: isEn,
      sectionsById: sectionMetaById,
      itemByKey: itemByKey,
    );

    return _ToolkitLayoutConsumer(
      builder: (context, layoutConfig, layoutController) {
        final pinnedItems = <ToolkitItem>[
          for (final key in layoutConfig.pinnedItemKeys)
            if (!layoutConfig.hiddenItemKeys.contains(key) &&
                itemByKey.containsKey(key))
              itemByKey[key]!,
        ];

        final resolvedSections = <({
          ToolkitSectionLayout layout,
          ToolkitSectionMeta meta,
          List<ToolkitItem> items,
        })>[];

        for (final section in layoutConfig.sections) {
          if (!section.isVisible) continue;
          final meta = sectionMetaById[section.sectionId];
          if (meta == null) continue;
          final visibleItems = <ToolkitItem>[
            for (final key in section.itemKeys)
              if (!layoutConfig.hiddenItemKeys.contains(key) &&
                  itemByKey.containsKey(key))
                itemByKey[key]!,
          ];
          if (visibleItems.isEmpty) continue;
          resolvedSections.add((
            layout: section,
            meta: meta,
            items: visibleItems,
          ));
        }

        final slivers = <Widget>[];

        if (layoutConfig.showBanner) {
          slivers.add(
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              sliver: SliverToBoxAdapter(
                child: _buildSuiteBanner(isEn),
              ),
            ),
          );
        }

        if (pinnedItems.isNotEmpty) {
          slivers.add(
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                layoutConfig.showBanner ? 12 : 8,
                16,
                10,
              ),
              sliver: SliverToBoxAdapter(
                child: ToolkitSectionHeader(
                  icon: const Icon(
                    Icons.push_pin_rounded,
                    size: 18,
                    color: Color(0xFF8D4E00),
                  ),
                  title: isEn ? 'Pinned Shortcuts' : 'Disematkan',
                  subtitle: isEn
                      ? 'Your priority barista tools'
                      : 'Akses cepat alat prioritas Anda',
                  badgeBg: const Color(0xFFFFF8E1),
                  borderColor: const Color(0xFFFFD54F),
                  trailing: _SectionBadgePill(
                    label: '${pinnedItems.length} PIN',
                    bg: const Color(0xFFFFF8E1),
                    border: const Color(0xFFFFD54F),
                    textColor: const Color(0xFF8D4E00),
                  ),
                ),
              ),
            ),
          );
          slivers.add(
            _buildItemsSliver(
              pinnedItems,
              density: layoutConfig.gridDensity,
            ),
          );
        }

        for (var i = 0; i < resolvedSections.length; i++) {
          final entry = resolvedSections[i];
          final isFirstHeader =
              i == 0 && !layoutConfig.showBanner && pinnedItems.isEmpty;
          final topSpacing = i == 0 && layoutConfig.showBanner && pinnedItems.isEmpty
              ? 12.0
              : (isFirstHeader ? 8.0 : 16.0);

          slivers.add(
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                topSpacing,
                16,
                entry.layout.isCollapsed ? 0 : 10,
              ),
              sliver: SliverToBoxAdapter(
                child: ToolkitSectionHeader(
                  icon: entry.meta.icon,
                  title: entry.meta.title,
                  subtitle: entry.meta.subtitle,
                  badgeBg: entry.meta.badgeBg,
                  borderColor: entry.meta.borderColor,
                  trailing: entry.meta.trailingBuilder?.call(
                    entry.items.length,
                    lockCloud,
                  ),
                  isCollapsed: entry.layout.isCollapsed,
                  onTap: layoutController == null
                      ? null
                      : () => layoutController
                          .toggleSectionCollapsed(entry.layout.sectionId),
                ),
              ),
            ),
          );

          if (!entry.layout.isCollapsed) {
            slivers.add(
              _buildItemsSliver(
                entry.items,
                density: layoutConfig.gridDensity,
              ),
            );
          }
        }

        slivers.add(
          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
        );

        return Scaffold(
          backgroundColor: AppTheme.bgCream,
          appBar: AppBar(
            title: Text(isEn ? 'Barista Precision Toolkit' : 'Barista Toolkit'),
            centerTitle: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _ToolkitSettingsActionButton(
                  isCustomized: layoutConfig.isCustomized,
                  tooltip: isEn
                      ? 'Customize Toolkit Layout'
                      : 'Atur Urutan & Posisi Toolkit',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ToolkitLayoutSettingsScreen(
                          catalog: catalogSnapshot,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          body: CustomScrollView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(640),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: slivers,
          ),
        );
      },
    );
  }

  Widget _buildSuiteBanner(bool isEn) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryBrown,
            AppTheme.primaryBrown.withValues(alpha: 0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBrown.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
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
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGold.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'PROFESSIONAL PRO SUITE',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppTheme.accentGold,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isEn ? 'Complete Barista Suite' : 'Peralatan Presisi Barista',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CupertinoIcons.sparkles,
              color: AppTheme.accentGold,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSliver(
    List<ToolkitItem> items, {
    required ToolkitGridDensity density,
  }) {
    switch (density) {
      case ToolkitGridDensity.comfortable2Col:
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 106,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => RepaintBoundary(
                child: ToolkitCard(tool: items[index]),
              ),
              childCount: items.length,
            ),
          ),
        );
      case ToolkitGridDensity.compact3Col:
        final width = MediaQuery.sizeOf(context).width;
        final cols = width >= 600 ? 4 : 3;
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: 98,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => RepaintBoundary(
                child: ToolkitCard(
                  tool: items[index],
                  compact: true,
                ),
              ),
              childCount: items.length,
            ),
          ),
        );
      case ToolkitGridDensity.list1Col:
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: EdgeInsets.only(
                  bottom: index == items.length - 1 ? 0 : 8,
                ),
                child: RepaintBoundary(
                  child: ToolkitCard(
                    tool: items[index],
                    listMode: true,
                  ),
                ),
              ),
              childCount: items.length,
            ),
          ),
        );
    }
  }
}

class _ToolkitLayoutConsumer extends StatelessWidget {
  final Widget Function(
    BuildContext context,
    ToolkitLayoutConfig config,
    ToolkitLayoutController? controller,
  ) builder;

  const _ToolkitLayoutConsumer({required this.builder});

  @override
  Widget build(BuildContext context) {
    final hasProviderScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
                null ||
            context.findAncestorWidgetOfExactType<ProviderScope>() != null;

    if (!hasProviderScope) {
      return builder(context, ToolkitLayoutConfig.defaults(), null);
    }

    return Consumer(
      builder: (context, ref, _) {
        final config = ref.watch(
          toolkitLayoutProvider.select((s) => s.config),
        );
        final ctrl = ref.read(toolkitLayoutProvider.notifier);
        return builder(context, config, ctrl);
      },
    );
  }
}

class _ToolkitSettingsActionButton extends StatelessWidget {
  final bool isCustomized;
  final String tooltip;
  final VoidCallback onPressed;

  const _ToolkitSettingsActionButton({
    required this.isCustomized,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              key: const Key('toolkit_layout_settings_button'),
              borderRadius: BorderRadius.circular(11),
              onTap: onPressed,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isCustomized
                        ? AppTheme.accentAmber.withValues(alpha: 0.75)
                        : AppTheme.borderWarm,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.settings_rounded,
                  size: 20,
                  color: AppTheme.primaryBrown,
                ),
              ),
            ),
          ),
          if (isCustomized)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.bgCream, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionBadgePill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color border;
  final Color textColor;

  const _SectionBadgePill({
    required this.label,
    required this.bg,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _ProSectionBadge extends StatelessWidget {
  const _ProSectionBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFB74D), width: 0.8),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.lock_fill, size: 10, color: Color(0xFFE65100)),
          SizedBox(width: 3),
          Text(
            'BARISTA PRO',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFE65100),
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
