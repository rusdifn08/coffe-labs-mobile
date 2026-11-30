import 'package:flutter/material.dart';

import '../../../screens/bean_radar_screen.dart';
import '../../../screens/social_coffee_screen.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/toolkit_vector_icons.dart';
import '../../live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';

class _QuickAccessSpec {
  final String title;
  final String? iconType;
  final IconData? iconData;
  final Color primaryColor;
  final Color secondaryColor;
  final Color bgColor;
  final Color borderColor;
  final Widget Function() destinationBuilder;

  const _QuickAccessSpec({
    required this.title,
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
class HomeQuickAccessSection extends StatelessWidget {
  final bool isEn;

  const HomeQuickAccessSection({
    super.key,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bool isExpandedLayout =
        media.orientation == Orientation.landscape || media.size.width >= 600;

    final socialSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Social Coffee' : 'Social',
      iconType: 'social',
      primaryColor: const Color(0xFFE91E63),
      secondaryColor: const Color(0xFFFF80AB),
      bgColor: const Color(0xFFFCE4EC),
      borderColor: const Color(0xFFF8BBD0),
      destinationBuilder: () => const SocialCoffeeScreen(),
    );

    final liveSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Live Brewing' : 'Live',
      iconData: Icons.sensors_rounded,
      primaryColor: const Color(0xFF8D4E00),
      secondaryColor: const Color(0xFFECA400),
      bgColor: const Color(0xFFFFF8E1),
      borderColor: const Color(0xFFFFE082),
      destinationBuilder: () => const CustomerLiveBrewTrackerScreen(),
    );

    final radarSpec = _QuickAccessSpec(
      title: isExpandedLayout ? 'Beans Radar' : 'Radar',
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'Quick Access' : 'Akses Cepat',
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
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required _QuickAccessSpec spec,
    required bool isExpandedLayout,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => spec.destinationBuilder()),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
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
        ),
      ),
    );
  }
}
