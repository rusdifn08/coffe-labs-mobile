import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../models/business_pos_models.dart';
import '../../../theme/business_theme.dart';

/// Koleksi ikon SVG buatan sendiri (handcrafted) beresolusi tinggi khusus Mode Business.
/// Setiap ikon dirancang unik merepresentasikan fungsi kartu secara visual:
/// Omset, Transaksi, Cup Penjualan, Rata-rata Order, Kasir POS, Display Kiosk,
/// Stock Opname, Rekap Shift, dan Logo Emblem Kafe yang dapat dikustomisasi.
class BusinessSvgIcon {
  // 1. OMSET HARI INI (Growth Chart + Golden Coffee Bean)
  static Widget omset({double size = 28, Color? color}) {
    final c = _toHex(color ?? BusinessTheme.goldAccent);
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="40" height="40" rx="12" fill="$c" fill-opacity="0.14"/>
  <rect x="4" y="4" width="40" height="40" rx="12" stroke="$c" stroke-width="1.8" stroke-opacity="0.4"/>
  <!-- Bar chart bars -->
  <rect x="11" y="27" width="5" height="11" rx="2" fill="$c" fill-opacity="0.5"/>
  <rect x="19" y="21" width="5" height="17" rx="2" fill="$c" fill-opacity="0.7"/>
  <rect x="27" y="15" width="5" height="23" rx="2" fill="$c"/>
  <!-- Trend Arrow -->
  <path d="M12 23L20 16L27 20L36 10" stroke="$c" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M30 10H36V16" stroke="$c" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
  <!-- Golden Bean Coin -->
  <circle cx="36" cy="30" r="6" fill="$c"/>
  <path d="M36 26.5C34.5 28 34.5 32 36 33.5C37.5 32 37.5 28 36 26.5Z" fill="#1E1B18"/>
  <path d="M36 27C35.2 28.5 36.8 31.5 36 33" stroke="#1E1B18" stroke-width="1.2" stroke-linecap="round"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 2. TRANSAKSI (Digital POS Receipt Docket + Checkmark Seal)
  static Widget transactions({double size = 28, Color? color}) {
    final c = _toHex(color ?? const Color(0xFF60A5FA));
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="40" height="40" rx="12" fill="$c" fill-opacity="0.14"/>
  <rect x="4" y="4" width="40" height="40" rx="12" stroke="$c" stroke-width="1.8" stroke-opacity="0.4"/>
  <!-- Receipt Paper -->
  <path d="M14 10H34V38L30 35.5L26 38L22 35.5L18 38L14 35.5V10Z" fill="$c" fill-opacity="0.2" stroke="$c" stroke-width="1.8" stroke-linejoin="round"/>
  <!-- Receipt Lines -->
  <line x1="18" y1="16" x2="30" y2="16" stroke="$c" stroke-width="2" stroke-linecap="round"/>
  <line x1="18" y1="21" x2="26" y2="21" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
  <line x1="18" y1="26" x2="28" y2="26" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
  <!-- Checkmark Badge -->
  <circle cx="32" cy="30" r="6.5" fill="$c"/>
  <path d="M29.5 30L31.5 32L35 28" stroke="#1E1B18" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 3. CUP PENJUALAN (Specialty Tulip Cup + Latte Art Heart)
  static Widget cupsSold({double size = 28, Color? color}) {
    final c = _toHex(color ?? BusinessTheme.goldAccent);
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="40" height="40" rx="12" fill="$c" fill-opacity="0.14"/>
  <rect x="4" y="4" width="40" height="40" rx="12" stroke="$c" stroke-width="1.8" stroke-opacity="0.4"/>
  <!-- Aroma Steam -->
  <path d="M19 11C18 13.5 20.5 14.5 19.5 17" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M24 9C23 12 25.5 13.5 24.5 17" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M29 11C28 13.5 30.5 14.5 29.5 17" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
  <!-- Cup Body -->
  <path d="M13 19H33C33 28 29.5 32 23 32C16.5 32 13 28 13 19Z" fill="$c" fill-opacity="0.25" stroke="$c" stroke-width="2"/>
  <!-- Cup Handle -->
  <path d="M33 21C36.5 21 38 23 38 25C38 27.5 35.5 29 32.5 29" stroke="$c" stroke-width="2" stroke-linecap="round"/>
  <!-- Saucer Base -->
  <path d="M11 35H35" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <!-- Latte Art Heart on top -->
  <path d="M23 23C21.5 20.5 18 22 20.5 25L23 27.5L25.5 25C28 22 24.5 20.5 23 23Z" fill="$c"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 4. RATA-RATA ORDER (Precision Barista Scale & Basket)
  static Widget averageOrder({double size = 28, Color? color}) {
    final c = _toHex(color ?? const Color(0xFF34D399));
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="40" height="40" rx="12" fill="$c" fill-opacity="0.14"/>
  <rect x="4" y="4" width="40" height="40" rx="12" stroke="$c" stroke-width="1.8" stroke-opacity="0.4"/>
  <!-- Scale Platform -->
  <rect x="11" y="16" width="26" height="18" rx="4" fill="$c" fill-opacity="0.2" stroke="$c" stroke-width="2"/>
  <!-- LCD Display -->
  <rect x="15" y="24" width="18" height="6" rx="2" fill="#1E1B18"/>
  <circle cx="18" cy="27" r="1" fill="$c"/>
  <circle cx="21" cy="27" r="1" fill="$c"/>
  <circle cx="24" cy="27" r="1" fill="$c"/>
  <text x="27" y="28.5" fill="$c" font-size="5" font-family="monospace" font-weight="bold">g</text>
  <!-- Tamper icon on platform -->
  <path d="M21 12H27V14C27 15 25.5 16 24 16C22.5 16 21 15 21 14V12Z" fill="$c"/>
  <path d="M22 10H26V12H22V10Z" fill="$c"/>
  <!-- Currency sign floating -->
  <circle cx="34" cy="14" r="5" fill="$c"/>
  <text x="32" y="16.5" fill="#1E1B18" font-size="7" font-weight="bold">R</text>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 5. AKSI CEPAT: KASIR POS (Touch Screen Register & Dripper)
  static Widget posCashier({double size = 32, Color? color}) {
    final c = _toHex(color ?? BusinessTheme.goldAccent);
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <!-- POS Monitor -->
  <rect x="8" y="10" width="32" height="22" rx="4" fill="$c" fill-opacity="0.2" stroke="$c" stroke-width="2"/>
  <!-- Stand & Base -->
  <path d="M24 32V38M17 38H31" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <!-- Screen grid menu items -->
  <rect x="12" y="14" width="6" height="6" rx="1.5" fill="$c"/>
  <rect x="21" y="14" width="6" height="6" rx="1.5" fill="$c" fill-opacity="0.6"/>
  <rect x="30" y="14" width="6" height="6" rx="1.5" fill="$c" fill-opacity="0.6"/>
  <rect x="12" y="23" width="15" height="5" rx="1.5" fill="$c" fill-opacity="0.4"/>
  <!-- Quick checkout button on screen -->
  <rect x="29" y="23" width="7" height="5" rx="1.5" fill="$c"/>
  <!-- Small Card swipe slot -->
  <path d="M38 18H42V26H38" stroke="$c" stroke-width="1.8" stroke-linecap="round"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 6. AKSI CEPAT: DISPLAY KIOSK (AMOLED Dual Bezel Showcase)
  static Widget displayKiosk({double size = 32, Color? color}) {
    final c = _toHex(color ?? const Color(0xFF60A5FA));
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <!-- Kiosk Totem Body -->
  <rect x="12" y="6" width="24" height="34" rx="4" fill="#141311" stroke="$c" stroke-width="2"/>
  <!-- Outer Bezel accent -->
  <rect x="15" y="9" width="18" height="26" rx="2" fill="$c" fill-opacity="0.15"/>
  <!-- Showcase Coffee Cup on Kiosk screen -->
  <path d="M19 20H27C27 24 25.5 26 23 26C20.5 26 19 24 19 20Z" fill="$c"/>
  <path d="M27 21C28.5 21 29.5 22 29.5 23C29.5 24 28.5 25 27 25" stroke="$c" stroke-width="1.2"/>
  <path d="M18 28H28" stroke="$c" stroke-width="1.4" stroke-linecap="round"/>
  <!-- Price Pill on screen -->
  <rect x="18" y="13" width="12" height="4" rx="2" fill="$c"/>
  <!-- Pedestal Base -->
  <path d="M9 40H39" stroke="$c" stroke-width="3" stroke-linecap="round"/>
  <circle cx="24" cy="37" r="1.5" fill="$c"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 7. AKSI CEPAT: STOCK OPNAME (Coffee Bean Jar & Storage Box)
  static Widget stockOpname({double size = 32, Color? color}) {
    final c = _toHex(color ?? const Color(0xFF34D399));
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <!-- Storage Container / Bin -->
  <path d="M10 16L24 10L38 16L24 22L10 16Z" fill="$c" fill-opacity="0.3" stroke="$c" stroke-width="2" stroke-linejoin="round"/>
  <path d="M10 16V32L24 38V22" fill="$c" fill-opacity="0.2" stroke="$c" stroke-width="2" stroke-linejoin="round"/>
  <path d="M38 16V32L24 38V22" fill="$c" fill-opacity="0.15" stroke="$c" stroke-width="2" stroke-linejoin="round"/>
  <!-- Center Inventory check badge -->
  <circle cx="24" cy="27" r="5" fill="$c"/>
  <path d="M22 27L23.5 28.5L26 25.5" stroke="#1E1B18" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 8. AKSI CEPAT: REKAP SHIFT (Shift Clock & Cashier Ribbon)
  static Widget shiftReport({double size = 32, Color? color}) {
    final c = _toHex(color ?? const Color(0xFFF472B6));
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <!-- Circular Shift Clock Face -->
  <circle cx="24" cy="22" r="14" fill="$c" fill-opacity="0.15" stroke="$c" stroke-width="2"/>
  <!-- Clock Hands pointing to shift hour -->
  <line x1="24" y1="22" x2="24" y2="14" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <line x1="24" y1="22" x2="31" y2="22" stroke="$c" stroke-width="2" stroke-linecap="round"/>
  <circle cx="24" cy="22" r="2.5" fill="$c"/>
  <!-- Financial Ribbon / Audit Stamp -->
  <path d="M16 33L13 41L19 39L24 42L29 39L35 41L32 33" fill="$c" stroke="$c" stroke-width="1.5" stroke-linejoin="round"/>
  <line x1="18" y1="36" x2="30" y2="36" stroke="#1E1B18" stroke-width="1.8"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 9. ESTIMASI KAPASITAS SEDUH (Hourglass Portafilter)
  static Widget brewCapacity({double size = 26, Color? color}) {
    final c = _toHex(color ?? BusinessTheme.goldAccent);
    final svg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <!-- Hourglass Portafilter hybrid -->
  <path d="M14 10H34" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M14 38H34" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M16 10C16 20 22 24 22 24C22 24 16 28 16 38" stroke="$c" stroke-width="2"/>
  <path d="M32 10C32 20 26 24 26 24C26 24 32 28 32 38" stroke="$c" stroke-width="2"/>
  <!-- Dripping Crema Droplet -->
  <circle cx="24" cy="28" r="2.2" fill="$c"/>
  <circle cx="24" cy="34" r="1.8" fill="$c"/>
  <!-- Handle extending right -->
  <rect x="33" y="22" width="7" height="4" rx="1.5" fill="$c"/>
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // 10. CAFE LOGO EMBLEM (8 emblem vektor specialty coffee profesional)
  static Widget cafeEmblem({
    required String logoType,
    double size = 44,
    Color? color,
  }) {
    final c = _toHex(color ?? BusinessTheme.goldAccent);
    const darkBg = '#1C1714';
    const ringBg = '#2E241E';
    String innerContent;

    switch (logoType) {
      case 'royal_portafilter':
        innerContent = '''
  <!-- Crowned Specialty Espresso Portafilter Crest -->
  <path d="M22 19L26 12L32 16.5L38 12L42 19H22Z" fill="$c"/>
  <circle cx="26" cy="11.2" r="1.4" fill="#FFF7DF"/>
  <circle cx="32" cy="10.2" r="1.6" fill="#FFF7DF"/>
  <circle cx="38" cy="11.2" r="1.4" fill="#FFF7DF"/>
  <circle cx="32" cy="31" r="10.5" fill="$c" fill-opacity="0.18" stroke="$c" stroke-width="2.4"/>
  <circle cx="32" cy="31" r="6.2" stroke="$c" stroke-width="1.3" stroke-dasharray="2.5 2"/>
  <path d="M29 41.5V48.5C29 49.6 29.8 50.5 31 50.5M35 41.5V48.5C35 49.6 34.2 50.5 33 50.5" stroke="$c" stroke-width="2.4" stroke-linecap="round"/>
  <rect x="42.5" y="28.2" width="12.5" height="5.6" rx="2.8" fill="$c"/>
  <line x1="45" y1="31" x2="52" y2="31" stroke="$darkBg" stroke-width="1.4" stroke-linecap="round"/>
''';
        break;

      case 'v60_dripper':
        innerContent = '''
  <!-- Precision Ribbed V60 Pour-Over & Server -->
  <path d="M16 19H48L37 37H27L16 19Z" fill="$c" fill-opacity="0.22" stroke="$c" stroke-width="2.4" stroke-linejoin="round"/>
  <path d="M22 19L29.5 36.5M28 19L31.5 36.5M36 19L32.5 36.5M42 19L34.5 36.5" stroke="$c" stroke-width="1.2" stroke-opacity="0.78"/>
  <path d="M13 19H51" stroke="#FFF7DF" stroke-width="2.4" stroke-linecap="round"/>
  <rect x="23" y="37" width="18" height="3.2" rx="1.6" fill="$c"/>
  <path d="M25 40.5L22 49C21.6 50.3 22.6 51.5 24 51.5H40C41.4 51.5 42.4 50.3 42 49L39 40.5" fill="$c" fill-opacity="0.28" stroke="$c" stroke-width="2"/>
  <path d="M27.5 14.5C27.5 12 30.5 12 30.5 9.5M34.5 14.5C34.5 12 37.5 12 37.5 9.5" stroke="#FFF7DF" stroke-width="1.6" stroke-linecap="round"/>
''';
        break;

      case 'botanical_leaf':
        innerContent = '''
  <!-- Specialty Arabica Cherry & Botanical Crest -->
  <path d="M17 47C25 40 35 29 45 16" stroke="$c" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M28 34C21 31 19 22 26 20C32 18.5 34 27 28 34Z" fill="$c" fill-opacity="0.34" stroke="$c" stroke-width="2"/>
  <path d="M35 26C42 29 48 25 47 19C46 13.5 39 17 35 26Z" fill="$c" fill-opacity="0.34" stroke="$c" stroke-width="2"/>
  <circle cx="26" cy="40" r="4.6" fill="$c"/>
  <circle cx="35.5" cy="36.5" r="4.2" fill="$c"/>
  <circle cx="31.5" cy="46.5" r="3.6" fill="#FFF7DF"/>
  <circle cx="24.5" cy="38.5" r="1.1" fill="#FFF7DF"/>
  <circle cx="34.2" cy="35.2" r="1" fill="#FFF7DF"/>
''';
        break;

      case 'geometric_cup':
        innerContent = '''
  <!-- Modern Architectural Hexagon Espresso Crest -->
  <polygon points="32,11 49,21 49,43 32,53 15,43 15,21" fill="$c" fill-opacity="0.16" stroke="$c" stroke-width="2.3"/>
  <polygon points="32,15.5 45,23 45,41 32,48.5 19,41 19,23" stroke="$c" stroke-width="1" stroke-opacity="0.65" fill="none"/>
  <path d="M23 27H41V34C41 39 37 42.5 32 42.5C27 42.5 23 39 23 34V27Z" fill="$c"/>
  <path d="M41 29H44C46 29 47 30.5 47 32.5C47 34.5 46 36 44 36H41" stroke="$c" stroke-width="2.2" fill="none"/>
  <path d="M27 21.5C27 19.5 30 19.5 30 17.5M34 21.5C34 19.5 37 19.5 37 17.5" stroke="#FFF7DF" stroke-width="1.8" stroke-linecap="round"/>
''';
        break;

      case 'steaming_pitcher':
        innerContent = '''
  <!-- Competition Milk Pitcher & Rosetta Crest -->
  <path d="M18 22L23 47H41L44 22H18Z" fill="$c" fill-opacity="0.25" stroke="$c" stroke-width="2.4" stroke-linejoin="round"/>
  <path d="M14 22H21" stroke="#FFF7DF" stroke-width="2.4" stroke-linecap="round"/>
  <path d="M44 26.5C48.5 27.5 50.5 30.5 50 34C49.5 38 45.5 40.5 41.5 40.5" stroke="$c" stroke-width="2.4" stroke-linecap="round"/>
  <path d="M31.5 39C28 36 28 30.5 31.5 28C35 30.5 35 36 31.5 39Z" fill="$c"/>
  <path d="M27 17C25 14 29 12 28 9M34 17C32 14 36 12 35 9" stroke="#FFF7DF" stroke-width="1.8" stroke-linecap="round"/>
''';
        break;

      case 'roaster_drum':
        innerContent = '''
  <!-- Craft Drum Roaster Emblem -->
  <rect x="17" y="19" width="24" height="15" rx="4" fill="$c" fill-opacity="0.24" stroke="$c" stroke-width="2.3"/>
  <circle cx="29" cy="26.5" r="4.2" fill="$c"/>
  <circle cx="29" cy="26.5" r="1.5" fill="$darkBg"/>
  <path d="M41 26.5H48V30.5" stroke="#FFF7DF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
  <ellipse cx="32" cy="43.5" rx="14" ry="4.5" fill="$c" fill-opacity="0.3" stroke="$c" stroke-width="2"/>
  <path d="M25 38.5C26 36.5 27.5 36.5 28 38.5M32 38.5C33 36.5 34.5 36.5 35 38.5M38 38.5C39 36.5 40.5 36.5 41 38.5" stroke="#FFF7DF" stroke-width="1.5" stroke-linecap="round"/>
''';
        break;

      case 'chemist_chemex':
        innerContent = '''
  <!-- Hourglass Slow-Bar Decanter Crest -->
  <path d="M21 14H43L35.5 29L44 46.5C44.5 47.8 43.6 49.5 42 49.5H22C20.4 49.5 19.5 47.8 20 46.5L28.5 29L21 14Z" fill="$c" fill-opacity="0.24" stroke="$c" stroke-width="2.3" stroke-linejoin="round"/>
  <rect x="26" y="26.5" width="12" height="5.5" rx="1.6" fill="$c"/>
  <circle cx="32" cy="29.2" r="1.4" fill="#FFF7DF"/>
  <path d="M24 41.5C28 39.5 36 43.5 40 41.5V46.5H24V41.5Z" fill="$c"/>
  <path d="M32 9.5C30.5 11 33.5 12.5 32 14" stroke="#FFF7DF" stroke-width="1.5" stroke-linecap="round"/>
''';
        break;

      case 'flame_bean':
      default:
        innerContent = '''
  <!-- Artisan Roast Flame & Split Arabica Crest -->
  <path d="M32 10C37.5 16.5 44.5 22 43 33.5C42 41.5 37 46 32 49.5C27 46 22 41.5 21 33.5C19.5 22 26.5 16.5 32 10Z" fill="$c" fill-opacity="0.26" stroke="$c" stroke-width="2.3" stroke-linejoin="round"/>
  <ellipse cx="32" cy="34" rx="7.2" ry="9.8" fill="$c"/>
  <path d="M32 25C29.4 30.5 34.6 36.5 32 43" stroke="$darkBg" stroke-width="2.1" stroke-linecap="round"/>
  <path d="M28 29.5C27.4 31.2 27.4 33 27.8 34.8" stroke="#FFF7DF" stroke-width="1.4" stroke-linecap="round"/>
''';
        break;
    }

    final svg = '''
<svg viewBox="0 0 64 64" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="32" cy="32" r="30" fill="$darkBg" stroke="$c" stroke-width="2.4"/>
  <circle cx="32" cy="32" r="26.2" fill="$ringBg" stroke="$c" stroke-opacity="0.32" stroke-width="1"/>
  $innerContent
</svg>
''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static final Map<String, Uint8List> _logoBytesCache = {};

  /// Merender logo toko secara konsisten di seluruh Business Mode (Sidebar, Home, Kasir, Setting, Struk).
  /// Mendukung foto upload custom berlatar transparan (`data:image/png;base64,...`), URL, path file,
  /// atau fallback ke 6 emblem SVG bawaan bila belum diunggah.
  static Widget storeLogo({
    BusinessStoreConfig? config,
    String logoType = 'flame_bean',
    String customLogoUrl = '',
    double size = 44,
    Color? color,
  }) {
    final effectiveType = config?.logoIconType ?? logoType;
    final effectiveUrl =
        (config?.customLogoUrl ?? customLogoUrl).trim();

    if (effectiveUrl.isEmpty) {
      return cafeEmblem(logoType: effectiveType, size: size, color: color);
    }

    Widget imageWidget;
    if (effectiveUrl.startsWith('data:image/')) {
      final commaIdx = effectiveUrl.indexOf(',');
      if (commaIdx != -1) {
        final b64 = effectiveUrl.substring(commaIdx + 1);
        final bytes = _logoBytesCache.putIfAbsent(effectiveUrl, () {
          if (_logoBytesCache.length >= 16) {
            _logoBytesCache.clear();
          }
          return base64Decode(b64);
        });
        imageWidget = Image.memory(
          bytes,
          width: size - 4,
          height: size - 4,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => cafeEmblem(
            logoType: effectiveType,
            size: size,
            color: color,
          ),
        );
      } else {
        return cafeEmblem(logoType: effectiveType, size: size, color: color);
      }
    } else if (effectiveUrl.startsWith('http://') ||
        effectiveUrl.startsWith('https://')) {
      imageWidget = Image.network(
        effectiveUrl,
        width: size - 4,
        height: size - 4,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => cafeEmblem(
          logoType: effectiveType,
          size: size,
          color: color,
        ),
      );
    } else {
      final file = File(effectiveUrl);
      if (!file.existsSync()) {
        return cafeEmblem(logoType: effectiveType, size: size, color: color);
      }
      imageWidget = Image.file(
        file,
        width: size - 4,
        height: size - 4,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => cafeEmblem(
          logoType: effectiveType,
          size: size,
          color: color,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: BusinessTheme.bgSurface,
        border: Border.all(
          color: color ?? BusinessTheme.goldAccent,
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: BusinessTheme.espressoPrimary.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: imageWidget,
        ),
      ),
    );
  }

  static String _toHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }
}
