import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../models/business_pos_models.dart';
import '../../../providers/workspace_mode_provider.dart';
import '../../../screens/recipe_feed_screen.dart';
import '../../../services/app_update_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../../widgets/notched_nav_bar_painter.dart';
import '../../business_radar/presentation/screens/business_radar_manager_screen.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import '../../live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';
import '../../review_studio/presentation/screens/google_review_qr_studio_screen.dart';
import '../../seller_store/presentation/screens/seller_store_hub_screen.dart';
import '../../table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import '../../waiter_call/presentation/controllers/waiter_call_controller.dart';
import '../../waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/business_stock_service.dart';
import '../widgets/business_module_bottom_nav_bar.dart';
import '../widgets/business_navbar_customizer_sheet.dart';
import '../widgets/business_svg_icons.dart';
import 'business_cashier_screen.dart';
import 'business_dashboard_home_screen.dart';
import 'business_display_hub_screen.dart';
import 'business_finance_screen.dart';
import 'business_menu_management_screen.dart';
import 'business_settings_screen.dart';
import 'business_social_coffee_screen.dart';
import 'business_stock_opname_screen.dart';

class _TabRebuildNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

class BusinessMainLayout extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const BusinessMainLayout({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<BusinessMainLayout> createState() => _BusinessMainLayoutState();
}

class _BusinessMainLayoutState extends ConsumerState<BusinessMainLayout> {
  late int _currentIndex;
  late final Set<int> _visitedTabs;
  bool _sidebarExpanded = true;
  int _lowStockCount = 0;
  BusinessStoreConfig _config = BusinessStoreConfig.defaultBarConfig();
  final _TabRebuildNotifier _tabRebuildNotifier = _TabRebuildNotifier();
  final GlobalKey<NavigatorState> _embeddedNavKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 13);
    _visitedTabs = {0, _currentIndex};
    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onStoreConfigUpdated);
    _loadConfigAndStock();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(workspaceModeProvider.notifier)
          .forceSetMode(WorkspaceMode.business);
      AppUpdateService.checkForUpdate(context: context, isManual: false);
    });
  }

  @override
  void dispose() {
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onStoreConfigUpdated);
    _tabRebuildNotifier.dispose();
    super.dispose();
  }

  void _onStoreConfigUpdated() {
    _loadConfigAndStock();
  }

  Future<void> _loadConfigAndStock() async {
    final conf = await BusinessPosApiService.fetchStoreConfig();
    final stock = await BusinessStockService.loadStockItems();
    if (!mounted) return;
    setState(() {
      if (conf != null) _config = conf;
      _lowStockCount = BusinessStockService.getLowStockAlertCount(stock);
    });
    _tabRebuildNotifier.trigger();
  }

  Widget _buildTabPage(int index) {
    final s = ref.read(businessEnterpriseProvider).settings;
    final isNavPinned = index <= 4 ||
        index == s.navSlotLeftIndex ||
        index == s.navSlotCenterIndex ||
        index == s.navSlotRightIndex;
    if (!isNavPinned && !_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    switch (index) {
      case 0:
        return BusinessDashboardHomeScreen(
          onNavigateToTab: _navigateToModuleTab,
          onSwitchToPersonal: _switchToPersonal,
        );
      case 1:
        return const BusinessCashierScreen(isEmbeddedInTab: true);
      case 2:
        return const BusinessDisplayHubScreen();
      case 3:
        return const BusinessStockOpnameScreen();
      case 4:
        return BusinessSettingsScreen(onSwitchToPersonal: _switchToPersonal);
      case 5:
        return const CustomerLiveBrewTrackerScreen();
      case 6:
        return const WaiterCallStudioScreen();
      case 7:
        return const BusinessFinanceScreen();
      case 8:
        return const BusinessRadarManagerScreen();
      case 9:
        return const AllInOneTableQrStudioScreen();
      case 10:
        return const SellerStoreHubScreen();
      case 11:
        return const BusinessMenuManagementScreen();
      case 12:
        return const RecipeFeedScreen(isEmbeddedInTab: true);
      case 13:
        return const GoogleReviewQrStudioScreen();
      case 14:
        return BusinessSocialCoffeeScreen(
          onNavigateToTab: _navigateToModuleTab,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _onTabSelected(int index) async {
    if (index == 7 && _currentIndex != 7) {
      final secCfg = await BusinessSecurityService.loadConfig();
      if (!mounted) return;
      if (secCfg.isScopeProtected(SecurityScope.financeAccess)) {
        final verified = await BusinessSecurityService.guardScope(
          context,
          scope: SecurityScope.financeAccess,
        );
        if (!verified || !mounted) return;
        ref
            .read(businessEnterpriseProvider.notifier)
            .unlockFinanceVaultWithSecurity();
      }
    }

    final centerIdx =
        ref.read(businessEnterpriseProvider).settings.navSlotCenterIndex;
    if (index == centerIdx) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    AudioService.playClick();
    setState(() {
      _visitedTabs.add(index);
      _currentIndex = index;
    });
    _tabRebuildNotifier.trigger();
  }

  Future<void> _navigateToModuleTab(int index) async {
    final mq = MediaQuery.of(context);
    final useSideNav = mq.orientation == Orientation.landscape || mq.size.width >= 750;
    final s = ref.read(businessEnterpriseProvider).settings;
    final isNavbarSlot = index <= 4 ||
        index == s.navSlotLeftIndex ||
        index == s.navSlotCenterIndex ||
        index == s.navSlotRightIndex;
    if (useSideNav || isNavbarSlot) {
      await _onTabSelected(index);
      return;
    }

    if (index == 7) {
      final secCfg = await BusinessSecurityService.loadConfig();
      if (!mounted) return;
      if (secCfg.isScopeProtected(SecurityScope.financeAccess)) {
        final verified = await BusinessSecurityService.guardScope(
          context,
          scope: SecurityScope.financeAccess,
        );
        if (!verified || !mounted) return;
        ref
            .read(businessEnterpriseProvider.notifier)
            .unlockFinanceVaultWithSecurity();
      }
    }

    HapticFeedback.selectionClick();
    AudioService.playClick();
    final Widget page;
    switch (index) {
      case 5:
        page = const CustomerLiveBrewTrackerScreen();
        break;
      case 6:
        page = const WaiterCallStudioScreen();
        break;
      case 7:
        page = const BusinessFinanceScreen();
        break;
      case 8:
        page = const BusinessRadarManagerScreen();
        break;
      case 9:
        page = const AllInOneTableQrStudioScreen();
        break;
      case 10:
        page = const SellerStoreHubScreen();
        break;
      case 11:
        page = const BusinessMenuManagementScreen();
        break;
      case 12:
        page = const RecipeFeedScreen();
        break;
      case 13:
        page = const GoogleReviewQrStudioScreen();
        break;
      case 14:
        page = BusinessSocialCoffeeScreen(
          onNavigateToTab: _navigateToModuleTab,
        );
        break;
      default:
        return;
    }
    final innerNav = _embeddedNavKey.currentState;
    if (innerNav != null) {
      innerNav.push(MaterialPageRoute(builder: (_) => page));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  Future<void> _switchToPersonal() async {
    final verified = await BusinessSecurityService.guardScope(
      context,
      scope: SecurityScope.exitToPersonalMode,
    );
    if (!verified || !mounted) return;

    await ref
        .read(workspaceModeProvider.notifier)
        .forceSetMode(WorkspaceMode.personalBrewer);
    if (!mounted) return;
    final rootNav = Navigator.of(context, rootNavigator: true);
    if (rootNav.canPop()) {
      rootNav.pop();
      return;
    }
    GoRouter.maybeOf(context)?.go(AppRoutes.home);
  }

  Widget _buildEmbeddedNavigator() {
    return Navigator(
      key: _embeddedNavKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: _tabRebuildNotifier,
          builder: (_, _) {
            final allPages = List<Widget>.generate(15, _buildTabPage);
            final safeIndex = _currentIndex.clamp(0, allPages.length - 1);
            return IndexedStack(
              index: safeIndex,
              children: allPages,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape;
    final isWide = mediaQuery.size.width >= 750;
    final useSideNav = isLandscape || isWide;

    final canExpand = mediaQuery.size.width >= 900;
    final isExpanded = canExpand && _sidebarExpanded;
    final embeddedContent = BusinessPortraitBottomInsetScope(
      extraBottomClearance: useSideNav ? 0.0 : 26.0,
      child: _buildEmbeddedNavigator(),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final innerNav = _embeddedNavKey.currentState;
        if (innerNav != null && innerNav.canPop()) {
          innerNav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: BusinessTheme.bgDark,
        body: useSideNav
            ? Row(
                children: [
                  _buildLandscapeSideNav(isExpanded: isExpanded, canToggle: canExpand),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: BusinessTheme.borderSubtle,
                  ),
                  Expanded(child: embeddedContent),
                ],
              )
            : embeddedContent,
        bottomNavigationBar: useSideNav ? null : _buildCustomElevatedNavBar(),
      ),
    );
  }

  Widget _buildLandscapeSideNav({
    required bool isExpanded,
    required bool canToggle,
  }) {
    final entState = ref.watch(businessEnterpriseProvider);
    final parkedCount = entState.parkedOrders.length;
    final waiterCalls = ref.watch(
      waiterCallControllerProvider.select((s) => s.activeCalls.length),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: isExpanded ? 228 : 82,
      decoration: BoxDecoration(
        color: BusinessTheme.navBarBg,
        boxShadow: [
          BoxShadow(
            color: BusinessTheme.espressoPrimary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(3, 0),
          ),
        ],
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showExpanded = isExpanded && constraints.maxWidth >= 190;
            final logoControl = Tooltip(
              message: canToggle
                  ? (isExpanded ? 'Ciutkan Sidebar' : 'Buka Sidebar')
                  : _config.storeName,
              child: InkWell(
                key: const Key('biz_sidebar_logo_toggle_btn'),
                borderRadius: BorderRadius.circular(22),
                onTap: canToggle
                    ? () => setState(() => _sidebarExpanded = !_sidebarExpanded)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 2,
                  ),
                  child: Row(
                    mainAxisSize:
                        showExpanded ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      BusinessSvgIcon.storeLogo(
                        config: _config,
                        size: 38,
                      ),
                      if (showExpanded) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _config.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: BusinessTheme.textLight,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              const Text(
                                'BUSINESS PRO',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: BusinessTheme.goldAccent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 9,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );

            return Column(
              children: [
                const SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: showExpanded ? 12 : 8),
                  child: Row(
                    mainAxisAlignment: showExpanded
                        ? MainAxisAlignment.spaceBetween
                        : MainAxisAlignment.center,
                    children: [
                      if (showExpanded) Expanded(child: logoControl) else logoControl,
                      if (canToggle && showExpanded)
                        IconButton(
                          key: const Key('biz_sidebar_collapse_btn'),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Ciutkan Sidebar',
                          onPressed: () =>
                              setState(() => _sidebarExpanded = false),
                          icon: const Icon(
                            Icons.menu_open_rounded,
                            size: 19,
                            color: BusinessTheme.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: showExpanded ? 10 : 6,
                      vertical: 4,
                    ),
                    children: [
                      if (showExpanded) _sectionLabel('OPERASIONAL UTAMA'),
                      _buildSidebarItem(
                        index: 0,
                        icon: CupertinoIcons.home,
                        activeIcon: CupertinoIcons.house_fill,
                        label: 'Home',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 1,
                        icon: CupertinoIcons.cart,
                        activeIcon: CupertinoIcons.cart_fill,
                        label: 'Kasir',
                        badgeCount: parkedCount,
                        badgeColor: BusinessTheme.goldAccent,
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 11,
                        icon: CupertinoIcons.square_list,
                        activeIcon: CupertinoIcons.square_list_fill,
                        label: 'Menu',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 2,
                        icon: CupertinoIcons.tv,
                        activeIcon: CupertinoIcons.tv_fill,
                        label: 'Display',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 3,
                        icon: CupertinoIcons.archivebox,
                        activeIcon: CupertinoIcons.archivebox_fill,
                        label: 'Stock',
                        badgeCount: _lowStockCount,
                        badgeColor: BusinessTheme.statusWarning,
                        isExpanded: showExpanded,
                      ),
                      const SizedBox(height: 8),
                      if (showExpanded) _sectionLabel('LAYANAN MEJA & TAMU'),
                      _buildSidebarItem(
                        index: 5,
                        icon: CupertinoIcons.flame,
                        activeIcon: CupertinoIcons.flame_fill,
                        label: 'Live Brew',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 6,
                        icon: CupertinoIcons.bell,
                        activeIcon: CupertinoIcons.bell_fill,
                        label: 'Waiters Call',
                        badgeCount: waiterCalls,
                        badgeColor: BusinessTheme.statusDanger,
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 13,
                        icon: Icons.star_outline_rounded,
                        activeIcon: Icons.star_rounded,
                        label: 'Google Review',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 9,
                        icon: Icons.qr_code_2_outlined,
                        activeIcon: Icons.qr_code_2_rounded,
                        label: 'QR Code 3 in 1',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 12,
                        icon: CupertinoIcons.book,
                        activeIcon: CupertinoIcons.book_fill,
                        label: 'World Recipes',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 14,
                        icon: CupertinoIcons.bubble_left_bubble_right,
                        activeIcon: CupertinoIcons.bubble_left_bubble_right_fill,
                        label: 'Social Coffee',
                        isExpanded: showExpanded,
                      ),
                      const SizedBox(height: 8),
                      if (showExpanded) _sectionLabel('BISNIS & KEUANGAN'),
                      _buildSidebarItem(
                        index: 7,
                        icon: CupertinoIcons.chart_bar,
                        activeIcon: CupertinoIcons.chart_bar_alt_fill,
                        label: 'Keuangan',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 8,
                        icon: Icons.radar_outlined,
                        activeIcon: Icons.radar_rounded,
                        label: 'Radar System',
                        isExpanded: showExpanded,
                      ),
                      _buildSidebarItem(
                        index: 10,
                        icon: Icons.storefront_outlined,
                        activeIcon: Icons.storefront_rounded,
                        label: 'Seller Hub',
                        isExpanded: showExpanded,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: EdgeInsets.fromLTRB(
                    showExpanded ? 10 : 6,
                    2,
                    showExpanded ? 10 : 6,
                    2,
                  ),
                  child: _buildSidebarItem(
                    index: 4,
                    icon: CupertinoIcons.gear_alt,
                    activeIcon: CupertinoIcons.gear_alt_fill,
                    label: 'Setting',
                    isExpanded: showExpanded,
                  ),
                ),

                Padding(
                  padding: EdgeInsets.fromLTRB(
                    showExpanded ? 10 : 8,
                    4,
                    showExpanded ? 10 : 8,
                    10,
                  ),
                  child: Tooltip(
                    message: 'Beralih ke Mode Personal',
                    child: InkWell(
                      onTap: _switchToPersonal,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: showExpanded ? 12 : 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: BusinessTheme.bgDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: BusinessTheme.borderHighlighted,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: showExpanded
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            const Icon(
                              CupertinoIcons.person_crop_circle,
                              size: 18,
                              color: BusinessTheme.espressoPrimary,
                            ),
                            if (showExpanded) ...[
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Mode Personal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: BusinessTheme.espressoPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 5),
      child: Text(
        text,
        style: const TextStyle(
          color: BusinessTheme.textMutedDark,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isExpanded,
    int badgeCount = 0,
    Color badgeColor = BusinessTheme.goldAccent,
  }) {
    final isSelected = _currentIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: isSelected
            ? BusinessTheme.goldAccent.withValues(alpha: 0.13)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('biz_sidebar_item_$index'),
          onTap: () => _onTabSelected(index),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isExpanded ? 11 : 4,
              vertical: isExpanded ? 9 : 7,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: isSelected
                  ? Border.all(
                      color: BusinessTheme.goldAccent.withValues(alpha: 0.38),
                      width: 1,
                    )
                  : null,
            ),
            child: isExpanded
                ? Row(
                    children: [
                      Icon(
                        isSelected ? activeIcon : icon,
                        size: 19,
                        color: isSelected
                            ? BusinessTheme.goldAccent
                            : BusinessTheme.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? BusinessTheme.espressoPrimary
                                : BusinessTheme.textSecondary,
                          ),
                        ),
                      ),
                      if (badgeCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            isSelected ? activeIcon : icon,
                            size: 20,
                            color: isSelected
                                ? BusinessTheme.goldAccent
                                : BusinessTheme.textMuted,
                          ),
                          if (badgeCount > 0)
                            Positioned(
                              right: -6,
                              top: -4,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? BusinessTheme.goldAccent
                              : BusinessTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomElevatedNavBar() {
    final entState = ref.watch(businessEnterpriseProvider);
    final s = entState.settings;
    final waiterCalls = ref.watch(
      waiterCallControllerProvider.select((w) => w.activeCalls.length),
    );
    final leftSlot = BusinessNavSlotOption.byTabIndex(
      s.navSlotLeftIndex,
      fallbackIndex: 1,
    );
    final centerSlot = BusinessNavSlotOption.byTabIndex(
      s.navSlotCenterIndex,
      fallbackIndex: 2,
    );
    final rightSlot = BusinessNavSlotOption.byTabIndex(
      s.navSlotRightIndex,
      fallbackIndex: 3,
    );

    int badgeFor(int tabIdx) {
      if (tabIdx == 1) return entState.parkedOrders.length;
      if (tabIdx == 3) return _lowStockCount;
      if (tabIdx == 6) return waiterCalls;
      return 0;
    }

    Color badgeColorFor(int tabIdx) {
      if (tabIdx == 6) return BusinessTheme.statusDanger;
      if (tabIdx == 3) return BusinessTheme.statusWarning;
      return BusinessTheme.goldAccent;
    }

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 68,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: const NotchedNavBarPainter(
                  backgroundColor: BusinessTheme.navBarBg,
                  borderColor: BusinessTheme.navBarBorder,
                  buttonCenterY: 3.0,
                  buttonRadius: 27.0,
                  gap: 5.0,
                  filletRadius: 14.0,
                  cornerRadius: 20.0,
                ),
              ),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  _buildSideNavItem(
                    btnKey: const Key('biz_bottom_nav_home'),
                    index: 0,
                    icon: CupertinoIcons.home,
                    activeIcon: CupertinoIcons.house_fill,
                    label: 'Home',
                  ),
                  _buildSideNavItem(
                    btnKey: const Key('biz_bottom_nav_left'),
                    index: leftSlot.tabIndex,
                    icon: leftSlot.icon,
                    activeIcon: leftSlot.activeIcon,
                    label: leftSlot.label,
                    badgeCount: badgeFor(leftSlot.tabIndex),
                    badgeColor: badgeColorFor(leftSlot.tabIndex),
                    onLongPress: () =>
                        showBusinessNavbarCustomizerSheet(context),
                  ),
                  const SizedBox(width: 88),
                  _buildSideNavItem(
                    btnKey: const Key('biz_bottom_nav_right'),
                    index: rightSlot.tabIndex,
                    icon: rightSlot.icon,
                    activeIcon: rightSlot.activeIcon,
                    label: rightSlot.label,
                    badgeCount: badgeFor(rightSlot.tabIndex),
                    badgeColor: badgeColorFor(rightSlot.tabIndex),
                    onLongPress: () =>
                        showBusinessNavbarCustomizerSheet(context),
                  ),
                  _buildSideNavItem(
                    btnKey: const Key('biz_bottom_nav_setting'),
                    index: 4,
                    icon: CupertinoIcons.gear_alt,
                    activeIcon: CupertinoIcons.gear_alt_fill,
                    label: 'Setting',
                  ),
                ],
              ),
            ),
            Positioned(
              top: -24,
              child: _buildElevatedCenterNavButton(
                centerSlot,
                badgeCount: badgeFor(centerSlot.tabIndex),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildElevatedCenterNavButton(
    BusinessNavSlotOption option, {
    int badgeCount = 0,
  }) {
    final isSelected = _currentIndex == option.tabIndex;

    return GestureDetector(
      key: const Key('biz_bottom_nav_center'),
      onTap: () => _onTabSelected(option.tabIndex),
      onLongPress: () => showBusinessNavbarCustomizerSheet(context),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isSelected
                        ? const [Color(0xFFC26A1B), Color(0xFFF59E0B)]
                        : const [Color(0xFF4E2710), Color(0xFF8D4925)],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: (isSelected
                              ? BusinessTheme.goldAccent
                              : BusinessTheme.espressoPrimary)
                          .withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    option.activeIcon,
                    size: 24,
                    color: Colors.white,
                  ),
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: BusinessTheme.statusDanger,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 82,
            child: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? BusinessTheme.goldAccent
                    : BusinessTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideNavItem({
    Key? btnKey,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    int badgeCount = 0,
    Color badgeColor = BusinessTheme.goldAccent,
    VoidCallback? onLongPress,
  }) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: InkWell(
        key: btnKey,
        onTap: () => _onTabSelected(index),
        onLongPress: onLongPress,
        splashColor: BusinessTheme.goldAccent.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 6),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected
                      ? BusinessTheme.goldAccent
                      : BusinessTheme.textMuted,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -5,
                    top: -3,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected
                      ? BusinessTheme.goldAccent
                      : BusinessTheme.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
