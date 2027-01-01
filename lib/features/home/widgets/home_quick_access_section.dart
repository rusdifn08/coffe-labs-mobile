import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/trial_access_policy.dart';
import '../../../screens/bean_radar_screen.dart';
import '../../../screens/social_coffee_screen.dart';
import '../../../services/auth_service.dart';
import '../../../services/subscription_service.dart';
import '../../../services/trial_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/toolkit_vector_icons.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/utils/auth_navigation_helper.dart';
import '../../live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';

class _QuickAccessSpec {
  final String title;
  final String lockSectionId;
  final String? iconType;
  final IconData? iconData;
  final Color primaryColor;
  final Color secondaryColor;
  final Color bgColor;
  final Color borderColor;
  final Widget Function() destinationBuilder;

  const _QuickAccessSpec({
    required this.title,
    required this.lockSectionId,
    this.iconType,
    this.iconData,
    required this.primaryColor,
    required this.secondaryColor,
    required this.bgColor,
    required this.borderColor,
    required this.destinationBuilder,
  });
}

/// Responsive Quick Access section on HomeScreen:
/// - Portrait smartphone: Social, Live, Radar
/// - Landscape / Tablet: Social Coffee, Beans Radar, Live Brewing
/// Seluruh kartu ini memakai server/cloud database sehingga dikunci ke Pro/Business Plan.
class HomeQuickAccessSection extends ConsumerWidget {
  final bool isEn;

  const HomeQuickAccessSection({
    super.key,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final bool isExpandedLayout =
        media.orientation == Orientation.landscape || media.size.width >= 600;
    final authUser = ref.watch(authControllerProvider).value;

    final socialSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Social Coffee' : 'Social',
      lockSectionId: 'social',
      iconType: 'social',
      primaryColor: const Color(0xFFE91E63),
      secondaryColor: const Color(0xFFFF80AB),
      bgColor: const Color(0xFFFCE4EC),
      borderColor: const Color(0xFFF8BBD0),
      destinationBuilder: () => const SocialCoffeeScreen(),
    );

    final liveSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Live Brewing' : 'Live',
      lockSectionId: 'live_brew',
      iconData: Icons.sensors_rounded,
      primaryColor: const Color(0xFF8D4E00),
      secondaryColor: const Color(0xFFECA400),
      bgColor: const Color(0xFFFFF8E1),
      borderColor: const Color(0xFFFFE082),
      destinationBuilder: () => const CustomerLiveBrewTrackerScreen(),
    );

    final radarSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Beans Radar' : 'Radar',
      lockSectionId: 'beans_radar',
      iconType: 'radar',
      primaryColor: const Color(0xFF00796B),
      secondaryColor: const Color(0xFF80CBC4),
      bgColor: const Color(0xFFE0F2F1),
      borderColor: const Color(0xFFB2DFDB),
      destinationBuilder: () => const BeanRadarScreen(),
    );

    final specs = isExpandedLayout
        ? [socialSpec, radarSpec, liveSpec]
        : [socialSpec, liveSpec, radarSpec];

    final isLockedByTier = !TrialService.isPaidProOrBusinessSync(user: authUser) &&
        !TrialService.isFeatureUnlockedSync(
          TrialFeature.cloudServerFeatures,
          user: authUser,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'Quick Access (Cloud Pro)' : 'Akses Cepat (Cloud Pro)',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF7D7268),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < specs.length; i++) ...[
              if (i > 0) SizedBox(width: isExpandedLayout ? 10 : 8),
              _buildCard(
                context: context,
                spec: specs[i],
                isExpandedLayout: isExpandedLayout,
                showProBadge: isLockedByTier,
              ),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _onTapCard(BuildContext context, _QuickAccessSpec spec) async {
    await TrialService.getPolicy();
    final user = await AuthService.getCurrentUser();
    final localSub = await SubscriptionService.isProOrBusiness();
    final locked = TrialService.isToolkitItemLocked(
      isTrial: !TrialService.isPaidProOrBusinessSync(
        user: user,
        localSubActive: localSub,
      ),
      sectionId: spec.lockSectionId,
      user: user,
      localSubActive: localSub,
    );
    if (!context.mounted) return;
    if (locked) {
      await TrialService.showToolkitLockedDialog(
        context: context,
        featureName: spec.title,
        onLoginTap: () => AuthNavigationHelper.openLoginScreen(context),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => spec.destinationBuilder()),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required _QuickAccessSpec spec,
    required bool isExpandedLayout,
    required bool showProBadge,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onTapCard(context, spec),
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  vertical: isExpandedLayout ? 10 : 8,
                  horizontal: isExpandedLayout ? 10 : 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.primaryBrown.withValues(alpha: 0.08),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: spec.primaryColor.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: spec.bgColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: spec.borderColor.withValues(alpha: 0.6),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: spec.iconData != null
                          ? Icon(
                              spec.iconData,
                              size: 18,
                              color: spec.primaryColor,
                            )
                          : ToolkitVectorIcon(
                              type: spec.iconType ?? 'social',
                              size: 17,
                              primaryColor: spec.primaryColor,
                              secondaryColor: spec.secondaryColor,
                            ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      spec.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isExpandedLayout ? 12 : 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2C2420),
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
              if (showProBadge)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: const Color(0xFFFFB74D),
                        width: 0.7,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.lock_fill,
                          size: 7.5,
                          color: Color(0xFFE65100),
                        ),
                        SizedBox(width: 2),
                        Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFE65100),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
