import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../services/business_pos_api_service.dart';

class BrandLogoPalette {
  final Color primaryColor;
  final Color accentColor;
  final Color surfaceColor;
  final Color textOnSurfaceColor;
  final IconData suggestedIcon;

  const BrandLogoPalette({
    required this.primaryColor,
    required this.accentColor,
    required this.surfaceColor,
    required this.textOnSurfaceColor,
    required this.suggestedIcon,
  });

  String get accentHex =>
      '#${(accentColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  String get primaryHex =>
      '#${(primaryColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Extracts representative brand palette colors & suggestive coffee icon from an uploaded logo.
class BrandLogoPaletteService {
  BrandLogoPaletteService._();

  static IconData iconForLogoType(String? iconType) {
    switch ((iconType ?? '').trim().toLowerCase()) {
      case 'bean':
      case 'roastery':
      case 'seed':
        return Icons.coffee_rounded;
      case 'espresso':
      case 'cup':
        return Icons.local_cafe_rounded;
      case 'bell':
      case 'waiter':
        return Icons.notifications_active_rounded;
      case 'star':
      case 'review':
        return Icons.star_rounded;
      case 'leaf':
      case 'matcha':
        return Icons.eco_rounded;
      default:
        return Icons.storefront_rounded;
    }
  }

  static Uint8List? decodeLogoDataUri(String? rawLogo) {
    final trimmed = rawLogo?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    try {
      if (trimmed.startsWith('data:image') && trimmed.contains(',')) {
        final b64 = trimmed.split(',').last.trim();
        return Uint8List.fromList(base64Decode(b64));
      }
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        return Uint8List.fromList(base64Decode(trimmed));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static BrandLogoPalette fallbackPalette({String? iconTypeHint}) {
    final icon = iconForLogoType(iconTypeHint);
    if ((iconTypeHint ?? '').toLowerCase().contains('leaf') ||
        (iconTypeHint ?? '').toLowerCase().contains('matcha')) {
      return const BrandLogoPalette(
        primaryColor: Color(0xFF1B4332),
        accentColor: Color(0xFF2D6A4F),
        surfaceColor: Color(0xFFF1F7F3),
        textOnSurfaceColor: Color(0xFF143326),
        suggestedIcon: Icons.eco_rounded,
      );
    }
    return BrandLogoPalette(
      primaryColor: const Color(0xFF2C1810),
      accentColor: const Color(0xFFC68B59),
      surfaceColor: const Color(0xFFFAF6F0),
      textOnSurfaceColor: const Color(0xFF2C1810),
      suggestedIcon: icon,
    );
  }

  static BrandLogoPalette extractFromImageBytes(
    Uint8List bytes, {
    String? iconTypeHint,
  }) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        return fallbackPalette(iconTypeHint: iconTypeHint);
      }
      final resized = decoded.width > 48 || decoded.height > 48
          ? img.copyResize(decoded, width: 48, height: 48)
          : decoded;

      final vibrantBuckets = <int, double>{};
      final allOpaqueBuckets = <int, int>{};

      for (var y = 0; y < resized.height; y++) {
        for (var x = 0; x < resized.width; x++) {
          final p = resized.getPixel(x, y);
          final a = p.a.toInt();
          if (a < 110) continue;
          final r = p.r.toInt().clamp(0, 255);
          final g = p.g.toInt().clamp(0, 255);
          final b = p.b.toInt().clamp(0, 255);

          final maxC = math.max(r, math.max(g, b));
          final minC = math.min(r, math.min(g, b));
          final lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
          final key = ((r >> 4) << 16) | ((g >> 4) << 8) | (b >> 4);

          if (lum < 0.94) {
            allOpaqueBuckets[key] = (allOpaqueBuckets[key] ?? 0) + 1;
          }

          // Prioritize vivid or brand-characteristic non-white/non-charcoal colors.
          if (lum > 0.08 && lum < 0.90) {
            final chroma = (maxC - minC) / 255.0;
            final weight = 1.0 + (chroma * 5.0);
            vibrantBuckets[key] = (vibrantBuckets[key] ?? 0) + weight;
          }
        }
      }

      Color decodeBucket(int bucketKey) {
        final rq = (bucketKey >> 16) & 0xF;
        final gq = (bucketKey >> 8) & 0xF;
        final bq = bucketKey & 0xF;
        return Color.fromARGB(
          255,
          (rq * 17).clamp(0, 255),
          (gq * 17).clamp(0, 255),
          (bq * 17).clamp(0, 255),
        );
      }

      if (vibrantBuckets.isEmpty && allOpaqueBuckets.isEmpty) {
        return fallbackPalette(iconTypeHint: iconTypeHint);
      }

      final sortedKeys = vibrantBuckets.isNotEmpty
          ? (vibrantBuckets.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .map((e) => e.key)
              .toList()
          : (allOpaqueBuckets.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .map((e) => e.key)
              .toList();

      final accentCandidate = decodeBucket(sortedKeys.first);
      Color secondaryCandidate = accentCandidate;
      for (final k in sortedKeys.skip(1)) {
        final c = decodeBucket(k);
        if (_colorDistance(accentCandidate, c) >= 70) {
          secondaryCandidate = c;
          break;
        }
      }

      // Ensure crisp legibility for primary dark ink & vibrant accent.
      final hslPrimary = HSLColor.fromColor(secondaryCandidate);
      final primary = hslPrimary.lightness > 0.35
          ? hslPrimary.withLightness(0.22).toColor()
          : secondaryCandidate;

      final hslAccent = HSLColor.fromColor(accentCandidate);
      final accent = hslAccent.lightness > 0.72
          ? hslAccent.withLightness(0.48).toColor()
          : (hslAccent.lightness < 0.20
              ? hslAccent.withLightness(0.38).toColor()
              : accentCandidate);

      final surface = Color.lerp(Colors.white, accent, 0.08) ?? const Color(0xFFFAF6F0);
      final textOnSurface = HSLColor.fromColor(primary).withLightness(0.16).toColor();

      return BrandLogoPalette(
        primaryColor: primary,
        accentColor: accent,
        surfaceColor: surface,
        textOnSurfaceColor: textOnSurface,
        suggestedIcon: _suggestIconFromColor(accent, iconTypeHint: iconTypeHint),
      );
    } catch (_) {
      return fallbackPalette(iconTypeHint: iconTypeHint);
    }
  }

  static Future<BrandLogoPalette> resolveFromStoreConfig({
    String? base64Override,
  }) async {
    final overrideBytes = decodeLogoDataUri(base64Override);
    if (overrideBytes != null) {
      return extractFromImageBytes(overrideBytes);
    }
    try {
      final cfg = await BusinessPosApiService.fetchStoreConfig();
      if (cfg == null) return fallbackPalette();
      final bytes = decodeLogoDataUri(cfg.customLogoUrl);
      if (bytes != null) {
        return extractFromImageBytes(bytes, iconTypeHint: cfg.logoIconType);
      }
      return fallbackPalette(iconTypeHint: cfg.logoIconType);
    } catch (_) {
      return fallbackPalette();
    }
  }

  static double _colorDistance(Color a, Color b) {
    final dr = ((a.r * 255.0) - (b.r * 255.0)).abs();
    final dg = ((a.g * 255.0) - (b.g * 255.0)).abs();
    final db = ((a.b * 255.0) - (b.b * 255.0)).abs();
    return math.sqrt(dr * dr + dg * dg + db * db);
  }

  static IconData _suggestIconFromColor(
    Color accent, {
    String? iconTypeHint,
  }) {
    if ((iconTypeHint ?? '').trim().isNotEmpty &&
        iconTypeHint != 'default') {
      return iconForLogoType(iconTypeHint);
    }
    final hue = HSLColor.fromColor(accent).hue;
    if (hue >= 85 && hue <= 165) return Icons.eco_rounded;
    if (hue >= 190 && hue <= 265) return Icons.local_cafe_rounded;
    return Icons.coffee_rounded;
  }
}
