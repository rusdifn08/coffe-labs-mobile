import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../domain/table_qr_suite_models.dart';

/// 1:1 Flutter visual representation matching [TableQrSuitePdfExporter].
/// Renders Live Brew, Panggil Waiters, and Google Review QR codes together
/// inside a single card scaled proportionally to the target millimeter aspect ratio.
class AllInOneTableQrCard extends StatelessWidget {
  final TableQrSuiteConfig config;
  final TableQrSeatItem? seatOverride;

  const AllInOneTableQrCard({
    super.key,
    required this.config,
    this.seatOverride,
  });

  Uint8List? _decodeLogo() {
    final raw = config.logoBase64?.trim() ?? '';
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seat = seatOverride ?? config.activeSeat;
    final theme = config.theme;
    final accent = config.effectiveAccentColor;
    final logoBytes = _decodeLogo();
    final activeQrs = config.activeQrs;

    return AspectRatio(
      aspectRatio: config.aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final s = math.max(120.0, math.min(w, h));

          return Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: theme.bgColor,
              borderRadius: BorderRadius.circular(s * 0.045),
              border: Border.all(color: theme.borderColor, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              s * 0.055,
              s * 0.048,
              s * 0.055,
              s * 0.042,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Accent Strip
                Container(
                  height: math.max(2.5, s * 0.017),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                SizedBox(height: s * 0.03),
                // Header: Optional Cafe Logo + Cafe Name + Seat Pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (logoBytes != null) ...[
                      Container(
                        width: s * 0.135,
                        height: s * 0.135,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: accent, width: 1.4),
                        ),
                        child: ClipOval(
                          child: Image.memory(
                            logoBytes,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      SizedBox(width: s * 0.03),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            config.tagline.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: (s * 0.029).clamp(6.5, 11.0),
                              fontWeight: FontWeight.w800,
                              color: accent,
                              letterSpacing: 0.7,
                            ),
                          ),
                          SizedBox(height: s * 0.005),
                          Text(
                            config.cafeDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: (s * 0.058).clamp(10.0, 20.0),
                              fontWeight: FontWeight.w800,
                              color: theme.textColor,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: s * 0.025),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: s * 0.036,
                        vertical: s * 0.016,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            seat.seatLabel.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: (s * 0.042).clamp(8.0, 14.0),
                              fontWeight: FontWeight.w900,
                              color: theme.isDark
                                  ? const Color(0xFF171311)
                                  : Colors.white,
                            ),
                          ),
                          if (config.showZoneBadge &&
                              seat.zoneArea.trim().isNotEmpty)
                            Text(
                              seat.zoneArea,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: (s * 0.025).clamp(6.0, 10.0),
                                fontWeight: FontWeight.w700,
                                color: theme.isDark
                                    ? const Color(0xFF2C1810)
                                    : const Color(0xFFF3F4F6),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: s * 0.016),
                Text(
                  config.headlineText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: (s * 0.036).clamp(7.5, 12.5),
                    fontWeight: FontWeight.w500,
                    color: theme.mutedColor,
                  ),
                ),
                SizedBox(height: s * 0.025),
                // Main 3-in-1 QR Section
                Expanded(
                  child: _buildArrangementBody(
                    activeQrs: activeQrs,
                    seat: seat,
                    accent: accent,
                    unitSize: s,
                  ),
                ),
                SizedBox(height: s * 0.022),
                // Footer Wi-Fi + Instagram / Branding
                _buildFooter(accent: accent, unitSize: s),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildArrangementBody({
    required List<TableQrKind> activeQrs,
    required TableQrSeatItem seat,
    required Color accent,
    required double unitSize,
  }) {
    if (activeQrs.length == 1) {
      final only = activeQrs.first;
      if (config.widthMm > config.heightMm * 1.12) {
        return _buildHorizontalTile(
          kind: only,
          seat: seat,
          unitSize: unitSize,
          accent: accent,
          isFeatured: true,
        );
      }
      return _buildVerticalTile(
        kind: only,
        seat: seat,
        unitSize: unitSize,
      );
    }

    if (activeQrs.length == 2) {
      final useVerticalStack =
          config.arrangement == TableQrLayoutArrangement.verticalCompactStack ||
              (config.arrangement ==
                      TableQrLayoutArrangement.oneFeaturedTwoSecondary &&
                  config.heightMm >= config.widthMm);
      if (useVerticalStack) {
        return Column(
          children: [
            Expanded(
              child: _buildHorizontalTile(
                kind: activeQrs[0],
                seat: seat,
                unitSize: unitSize,
                accent: accent,
              ),
            ),
            SizedBox(height: unitSize * 0.024),
            Expanded(
              child: _buildHorizontalTile(
                kind: activeQrs[1],
                seat: seat,
                unitSize: unitSize,
                accent: accent,
              ),
            ),
          ],
        );
      }
      return Row(
        children: [
          Expanded(
            child: _buildVerticalTile(
              kind: activeQrs[0],
              seat: seat,
              unitSize: unitSize,
            ),
          ),
          SizedBox(width: unitSize * 0.024),
          Expanded(
            child: _buildVerticalTile(
              kind: activeQrs[1],
              seat: seat,
              unitSize: unitSize,
            ),
          ),
        ],
      );
    }

    if (config.arrangement == TableQrLayoutArrangement.verticalCompactStack) {
      return Column(
        children: [
          for (var i = 0; i < activeQrs.length; i++) ...[
            if (i > 0) SizedBox(height: unitSize * 0.022),
            Expanded(
              child: _buildHorizontalTile(
                kind: activeQrs[i],
                seat: seat,
                unitSize: unitSize,
                accent: accent,
              ),
            ),
          ],
        ],
      );
    }

    if (config.arrangement ==
            TableQrLayoutArrangement.oneFeaturedTwoSecondary &&
        activeQrs.length >= 3) {
      final featured = activeQrs.contains(config.featuredQr)
          ? config.featuredQr
          : activeQrs.first;
      final secondary = activeQrs.where((e) => e != featured).toList();
      return Column(
        children: [
          Expanded(
            flex: 11,
            child: _buildHorizontalTile(
              kind: featured,
              seat: seat,
              unitSize: unitSize,
              accent: accent,
              isFeatured: true,
            ),
          ),
          SizedBox(height: unitSize * 0.022),
          Expanded(
            flex: 10,
            child: Row(
              children: [
                for (var i = 0; i < secondary.length; i++) ...[
                  if (i > 0) SizedBox(width: unitSize * 0.022),
                  Expanded(
                    child: _buildVerticalTile(
                      kind: secondary[i],
                      seat: seat,
                      unitSize: unitSize,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        for (var i = 0; i < activeQrs.length; i++) ...[
          if (i > 0) SizedBox(width: unitSize * 0.022),
          Expanded(
            child: _buildVerticalTile(
              kind: activeQrs[i],
              seat: seat,
              unitSize: unitSize,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVerticalTile({
    required TableQrKind kind,
    required TableQrSeatItem seat,
    required double unitSize,
  }) {
    final theme = config.theme;
    final qrData = config.urlFor(kind, seat: seat);

    return Container(
      padding: EdgeInsets.all(unitSize * 0.024),
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.borderColor, width: 0.9),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: unitSize * 0.024,
              vertical: unitSize * 0.008,
            ),
            decoration: BoxDecoration(
              color: kind.defaultAccentColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              kind.badgeText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (unitSize * 0.024).clamp(5.5, 9.5),
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
          ),
          SizedBox(height: unitSize * 0.012),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: EdgeInsets.all(unitSize * 0.015),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                    padding: EdgeInsets.zero,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF111827),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF111827),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: unitSize * 0.014),
          Text(
            config.titleFor(kind),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (unitSize * 0.036).clamp(7.0, 12.5),
              fontWeight: FontWeight.w800,
              color: theme.textColor,
            ),
          ),
          Text(
            config.captionFor(kind),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (unitSize * 0.024).clamp(5.5, 9.5),
              color: theme.mutedColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalTile({
    required TableQrKind kind,
    required TableQrSeatItem seat,
    required double unitSize,
    required Color accent,
    bool isFeatured = false,
  }) {
    final theme = config.theme;
    final qrData = config.urlFor(kind, seat: seat);

    return Container(
      padding: EdgeInsets.all(unitSize * 0.026),
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFeatured ? accent : theme.borderColor,
          width: isFeatured ? 1.4 : 0.9,
        ),
      ),
      child: Row(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              padding: EdgeInsets.all(unitSize * 0.016),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                padding: EdgeInsets.zero,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF111827),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF111827),
                ),
              ),
            ),
          ),
          SizedBox(width: unitSize * 0.03),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(40.0, box.maxWidth),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: unitSize * 0.025,
                            vertical: unitSize * 0.007,
                          ),
                          decoration: BoxDecoration(
                            color: kind.defaultAccentColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            kind.badgeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: (unitSize * 0.024).clamp(5.5, 9.5),
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(height: unitSize * 0.012),
                        Text(
                          config.titleFor(kind),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize:
                                (unitSize * (isFeatured ? 0.048 : 0.038))
                                    .clamp(8.5, 15.0),
                            fontWeight: FontWeight.w800,
                            color: theme.textColor,
                          ),
                        ),
                        SizedBox(height: unitSize * 0.004),
                        Text(
                          config.captionFor(kind),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: (unitSize * 0.027).clamp(6.0, 10.5),
                            color: theme.mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter({
    required Color accent,
    required double unitSize,
  }) {
    final theme = config.theme;
    final hasWifi =
        config.showWifiStrip && config.wifiSsid.trim().isNotEmpty;

    return Row(
      children: [
        if (hasWifi)
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: unitSize * 0.024,
                vertical: unitSize * 0.009,
              ),
              decoration: BoxDecoration(
                color: theme.surfaceColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: theme.borderColor, width: 0.7),
              ),
              child: Text(
                config.wifiPassword.trim().isNotEmpty
                    ? 'Wi-Fi: ${config.wifiSsid.trim()} • ${config.wifiPassword.trim()}'
                    : 'Wi-Fi: ${config.wifiSsid.trim()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (unitSize * 0.025).clamp(5.5, 9.5),
                  fontWeight: FontWeight.w700,
                  color: theme.textColor,
                ),
              ),
            ),
          )
        else
          Expanded(
            child: Text(
              config.footerNote,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (unitSize * 0.025).clamp(5.5, 9.5),
                color: theme.mutedColor,
              ),
            ),
          ),
        if (config.showFooterBranding) ...[
          SizedBox(width: unitSize * 0.025),
          Flexible(
            child: Text(
              config.instagramHandle.trim().isNotEmpty
                  ? '${config.instagramHandle.trim()} • Coffee Labs'
                  : 'Coffee Labs Smart Table',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: (unitSize * 0.025).clamp(5.5, 9.5),
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
