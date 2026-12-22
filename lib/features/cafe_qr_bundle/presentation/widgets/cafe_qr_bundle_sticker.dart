import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../domain/cafe_qr_bundle_models.dart';

class CafeQrBundleSticker extends StatelessWidget {
  final CafeQrBundleSpec spec;
  final double width;

  const CafeQrBundleSticker({
    super.key,
    required this.spec,
    this.width = 340,
  });

  @override
  Widget build(BuildContext context) {
    final theme = spec.theme;
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: theme.bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.accent.withValues(alpha: 0.5), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${spec.cafeName.toUpperCase()} • ${theme.styleTag.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.accent,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'SCAN MEJA ANDA',
            style: TextStyle(
              color: theme.fg,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${spec.seatLabel} • ${spec.zoneArea}',
            style: TextStyle(
              color: theme.fg.withValues(alpha: 0.72),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          if (spec.layout == CafeQrBundleLayout.stackedCards)
            ..._stacked(theme)
          else if (spec.layout == CafeQrBundleLayout.heroWaiter)
            ..._heroWaiter(theme)
          else
            _tripleRow(theme),
          const SizedBox(height: 12),
          Text(
            'Google Review  ·  Panggil Waiters  ·  Live Brew',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.fg.withValues(alpha: 0.55),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tripleRow(CafeQrBundleTheme theme) {
    return Row(
      children: [
        Expanded(
          child: _qrTile(
            theme,
            title: 'REVIEW',
            subtitle: 'Google',
            url: spec.googleReviewUrl,
            icon: Icons.star_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _qrTile(
            theme,
            title: 'WAITERS',
            subtitle: 'Panggil',
            url: spec.waiterCallUrl,
            icon: Icons.notifications_active_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _qrTile(
            theme,
            title: 'LIVE',
            subtitle: 'Brew',
            url: spec.liveBrewUrl,
            icon: Icons.sensors_rounded,
          ),
        ),
      ],
    );
  }

  List<Widget> _stacked(CafeQrBundleTheme theme) {
    return [
      _wideTile(
        theme,
        title: 'Beri Review Google',
        url: spec.googleReviewUrl,
        icon: Icons.star_rounded,
      ),
      const SizedBox(height: 8),
      _wideTile(
        theme,
        title: 'Panggil Waiters / Barista',
        url: spec.waiterCallUrl,
        icon: Icons.notifications_active_rounded,
      ),
      const SizedBox(height: 8),
      _wideTile(
        theme,
        title: 'Pantau Live Brew Meja',
        url: spec.liveBrewUrl,
        icon: Icons.sensors_rounded,
      ),
    ];
  }

  List<Widget> _heroWaiter(CafeQrBundleTheme theme) {
    return [
      _wideTile(
        theme,
        title: 'Panggil Waiters',
        url: spec.waiterCallUrl,
        icon: Icons.notifications_active_rounded,
        qrSize: 132,
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _qrTile(
              theme,
              title: 'REVIEW',
              subtitle: 'Google',
              url: spec.googleReviewUrl,
              icon: Icons.star_rounded,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _qrTile(
              theme,
              title: 'LIVE',
              subtitle: 'Brew',
              url: spec.liveBrewUrl,
              icon: Icons.sensors_rounded,
            ),
          ),
        ],
      ),
    ];
  }

  Widget _qrTile(
    CafeQrBundleTheme theme, {
    required String title,
    required String subtitle,
    required String url,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 14, color: theme.accent),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: theme.fg,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              color: theme.fg.withValues(alpha: 0.65),
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: QrImageView(
              data: url.trim().isEmpty ? 'https://brewingcoffee.vercel.app' : url,
              size: 72,
              backgroundColor: Colors.white,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideTile(
    CafeQrBundleTheme theme, {
    required String title,
    required String url,
    required IconData icon,
    double qrSize = 86,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: QrImageView(
              data: url.trim().isEmpty ? 'https://brewingcoffee.vercel.app' : url,
              size: qrSize,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: theme.accent),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    color: theme.fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Scan QR di sebelah kiri',
                  style: TextStyle(
                    color: theme.fg.withValues(alpha: 0.65),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
