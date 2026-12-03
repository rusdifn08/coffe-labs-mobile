import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/business_pos_models.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import '../../review_studio/presentation/controllers/review_studio_controller.dart';
import '../../table_qr_suite/domain/table_qr_suite_models.dart';
import '../../table_qr_suite/presentation/controllers/table_qr_suite_controller.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/store_logo_bg_remover_service.dart';
import 'business_svg_icons.dart';

/// Dialog terpadu untuk mengubah Foto/Logo Profil Toko (dengan fitur otomatis Hapus Background),
/// Nama Kafe, Tagline, Alamat Lengkap Struk, Catatan Footer Struk, dan Emblem Cadangan.
Future<BusinessStoreConfig?> showBusinessStoreProfileDialog(
  BuildContext context, {
  required WidgetRef ref,
  required BusinessStoreConfig currentConfig,
}) async {
  final ent = ref.read(businessEnterpriseProvider).settings;
  final nameController = TextEditingController(text: currentConfig.storeName);
  final taglineController = TextEditingController(text: currentConfig.storeTagline);
  final addressController = TextEditingController(text: ent.storeAddress);
  final footerController = TextEditingController(text: ent.receiptFooter);

  var selectedLogoType = currentConfig.logoIconType;
  var customLogoUrl = currentConfig.customLogoUrl;
  Uint8List? rawUploadedBytes;
  var removeBackground = true;
  var bgTolerance = 42.0;
  var isProcessingLogo = false;
  String? statusBanner;

  const logoOptions = [
    {'type': 'flame_bean', 'label': 'Roast Flame & Bean'},
    {'type': 'royal_portafilter', 'label': 'Royal Portafilter'},
    {'type': 'v60_dripper', 'label': 'V60 Origami Cone'},
    {'type': 'botanical_leaf', 'label': 'Arabica Branch'},
    {'type': 'geometric_cup', 'label': 'Modern Hexagon'},
    {'type': 'steaming_pitcher', 'label': 'Latte Pitcher'},
  ];

  final supportsCamera = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  BusinessStoreConfig? savedResult;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        Future<void> runBgProcess(Uint8List source) async {
          setDialogState(() {
            isProcessingLogo = true;
            statusBanner = removeBackground
                ? 'Menghapus latar belakang otomatis...'
                : 'Memproses foto logo toko...';
          });
          try {
            final res = await StoreLogoBgRemoverService.processLogoBytes(
              source,
              removeBackground: removeBackground,
              tolerance: bgTolerance.round(),
            );
            setDialogState(() {
              customLogoUrl = res.dataUri;
              isProcessingLogo = false;
              statusBanner = removeBackground
                  ? (res.backgroundRemoved
                      ? 'Background berhasil dihapus (PNG transparan ${res.width}×${res.height}px)'
                      : 'Foto sudah berlatar transparan (${res.width}×${res.height}px)')
                  : 'Foto profil toko siap digunakan (${res.width}×${res.height}px)';
            });
          } catch (e) {
            setDialogState(() {
              isProcessingLogo = false;
              statusBanner = 'Gagal memproses gambar: $e';
            });
          }
        }

        Future<void> pickFrom(ImageSource source) async {
          try {
            final picker = ImagePicker();
            final picked = await picker.pickImage(
              source: source,
              maxWidth: 1280,
              maxHeight: 1280,
            );
            if (picked == null) return;
            final bytes = await picked.readAsBytes();
            rawUploadedBytes = bytes;
            await runBgProcess(bytes);
          } catch (e) {
            setDialogState(() {
              isProcessingLogo = false;
              statusBanner = 'Tidak dapat membuka foto: $e';
            });
          }
        }

        final previewConfig = currentConfig.copyWith(
          logoIconType: selectedLogoType,
          customLogoUrl: customLogoUrl,
        );

        return AlertDialog(
          backgroundColor: BusinessTheme.cardElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Row(
            children: [
              Icon(
                CupertinoIcons.building_2_fill,
                color: BusinessTheme.goldAccent,
                size: 22,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ubah Foto, Profil & Alamat Toko',
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Foto Profil & Background Remover Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BusinessTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'FOTO PROFIL / LOGO TOKO',
                          style: TextStyle(
                            color: BusinessTheme.goldAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // Preview Checkerboard Transparan
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: BusinessTheme.bgSurface,
                                border: Border.all(
                                  color: BusinessTheme.goldAccent,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: CustomPaint(
                                  painter: _CheckerboardPainter(),
                                  child: Center(
                                    child: isProcessingLogo
                                        ? const SizedBox(
                                            width: 26,
                                            height: 26,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                              color: BusinessTheme.goldAccent,
                                            ),
                                          )
                                        : BusinessSvgIcon.storeLogo(
                                            config: previewConfig,
                                            size: 72,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: isProcessingLogo
                                            ? null
                                            : () => pickFrom(ImageSource.gallery),
                                        icon: const Icon(
                                          CupertinoIcons.photo_on_rectangle,
                                          size: 15,
                                        ),
                                        label: Text(
                                          customLogoUrl.isEmpty
                                              ? 'Upload Foto Toko'
                                              : 'Ganti Foto',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              BusinessTheme.espressoPrimary,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 9,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      if (supportsCamera)
                                        OutlinedButton.icon(
                                          onPressed: isProcessingLogo
                                              ? null
                                              : () => pickFrom(ImageSource.camera),
                                          icon: const Icon(
                                            CupertinoIcons.camera_fill,
                                            size: 15,
                                          ),
                                          label: const Text(
                                            'Kamera',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                BusinessTheme.espressoPrimary,
                                            side: const BorderSide(
                                              color:
                                                  BusinessTheme.borderHighlighted,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 9,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      if (customLogoUrl.isNotEmpty)
                                        TextButton.icon(
                                          onPressed: isProcessingLogo
                                              ? null
                                              : () => setDialogState(() {
                                                    customLogoUrl = '';
                                                    rawUploadedBytes = null;
                                                    statusBanner =
                                                        'Dikembalikan ke emblem vektor toko.';
                                                  }),
                                          icon: const Icon(
                                            CupertinoIcons.arrow_uturn_left,
                                            size: 14,
                                            color: BusinessTheme.statusDanger,
                                          ),
                                          label: const Text(
                                            'Reset',
                                            style: TextStyle(
                                              color: BusinessTheme.statusDanger,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Material(
                          type: MaterialType.transparency,
                          child: SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeTrackColor: BusinessTheme.statusSuccess,
                            title: const Text(
                              'Hapus Background Otomatis (Cutout PNG)',
                              style: TextStyle(
                                color: BusinessTheme.textLight,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: const Text(
                              'Hapus warna latar belakang foto logo agar menyatu elegan di Sidebar & Struk',
                              style: TextStyle(
                                color: BusinessTheme.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            value: removeBackground,
                            onChanged: (v) {
                              setDialogState(() => removeBackground = v);
                              if (rawUploadedBytes != null) {
                                runBgProcess(rawUploadedBytes!);
                              }
                            },
                          ),
                        ),
                        if (removeBackground && rawUploadedBytes != null) ...[
                          Row(
                            children: [
                              const Text(
                                'Toleransi Cutout',
                                style: TextStyle(
                                  color: BusinessTheme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: bgTolerance,
                                  min: 18,
                                  max: 95,
                                  divisions: 15,
                                  activeColor: BusinessTheme.goldAccent,
                                  label: bgTolerance.round().toString(),
                                  onChanged: (val) =>
                                      setDialogState(() => bgTolerance = val),
                                  onChangeEnd: (_) {
                                    if (rawUploadedBytes != null) {
                                      runBgProcess(rawUploadedBytes!);
                                    }
                                  },
                                ),
                              ),
                              Text(
                                '${bgTolerance.round()}',
                                style: const TextStyle(
                                  color: BusinessTheme.goldAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (statusBanner != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              statusBanner!,
                              style: const TextStyle(
                                color: BusinessTheme.statusSuccess,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Text(
                    'NAMA KAFE / RESTO',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameController,
                    style: const TextStyle(
                      color: BusinessTheme.textLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Contoh: Fugol Coffee, Kopi Kenangan Bar...',
                      hintStyle: const TextStyle(
                        color: BusinessTheme.textMutedDark,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: BusinessTheme.bgDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'DESKRIPSI / SLOGAN KAFE',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: taglineController,
                    style: const TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Contoh: Specialty Coffee Bar & Artisan Bakery',
                      hintStyle: const TextStyle(
                        color: BusinessTheme.textMutedDark,
                        fontSize: 12,
                      ),
                      filled: true,
                      fillColor: BusinessTheme.bgDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'ALAMAT LENGKAP STRUK & OUTLET',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: addressController,
                    minLines: 2,
                    maxLines: 3,
                    style: const TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Contoh: Jl. Riau No. 48, Bandung • 0812-3456-7890',
                      hintStyle: const TextStyle(
                        color: BusinessTheme.textMutedDark,
                        fontSize: 12,
                      ),
                      filled: true,
                      fillColor: BusinessTheme.bgDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'CATATAN FOOTER STRUK',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: footerController,
                    minLines: 2,
                    maxLines: 3,
                    style: const TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Terima kasih telah menikmati kopi kami!',
                      hintStyle: const TextStyle(
                        color: BusinessTheme.textMutedDark,
                        fontSize: 12,
                      ),
                      filled: true,
                      fillColor: BusinessTheme.bgDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ATAU PILIH EMBLEM VEKTOR KAFE',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: logoOptions.map((opt) {
                      final type = opt['type']!;
                      final isSelected =
                          customLogoUrl.isEmpty && selectedLogoType == type;
                      return InkWell(
                        onTap: () => setDialogState(() {
                          selectedLogoType = type;
                          customLogoUrl = '';
                          rawUploadedBytes = null;
                          statusBanner = null;
                        }),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? BusinessTheme.goldAccent.withValues(alpha: 0.14)
                                : BusinessTheme.bgDark,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? BusinessTheme.goldAccent
                                  : BusinessTheme.borderSubtle,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BusinessSvgIcon.cafeEmblem(
                                logoType: type,
                                size: 26,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                opt['label']!,
                                style: TextStyle(
                                  color: isSelected
                                      ? BusinessTheme.espressoPrimary
                                      : BusinessTheme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text(
                'Batal',
                style: TextStyle(color: BusinessTheme.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: isProcessingLogo
                  ? null
                  : () async {
                      final newName = nameController.text.trim();
                      final newTagline = taglineController.text.trim();
                      final newAddress = addressController.text.trim();
                      final newFooter = footerController.text.trim();
                      if (newName.isEmpty) return;

                      Navigator.pop(dialogCtx);
                      savedResult = await BusinessPosApiService.updateStoreConfig({
                        'store_name': newName,
                        'store_tagline': newTagline.isNotEmpty
                            ? newTagline
                            : currentConfig.storeTagline,
                        'logo_icon_type': selectedLogoType,
                        'custom_logo_url': customLogoUrl,
                      });
                      await ref
                          .read(businessEnterpriseProvider.notifier)
                          .updateSettings(
                            ent.copyWith(
                              storeAddress: newAddress,
                              receiptFooter: newFooter.isNotEmpty
                                  ? newFooter
                                  : 'Terima kasih telah menikmati kopi kami!',
                            ),
                          );
                      final nextSlug = sanitizeTableSlug(newName);
                      await ref
                          .read(liveBrewMirrorProvider.notifier)
                          .syncStoreIdentity(
                            cafeDisplayName: newName,
                            cafeSlug: nextSlug,
                            logoUrl: customLogoUrl,
                          );
                      ref.read(reviewStudioProvider.notifier).syncStoreName(newName);
                      unawaited(
                        ref
                            .read(tableQrSuiteProvider.notifier)
                            .syncFromCafeModules(silent: true),
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 11,
                ),
              ),
              child: const Text(
                'Simpan Perubahan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    ),
  );

  nameController.dispose();
  taglineController.dispose();
  addressController.dispose();
  footerController.dispose();
  return savedResult;
}

class _CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 7.0;
    final light = Paint()..color = const Color(0xFFFFFFFF);
    final dark = Paint()..color = const Color(0xFFEAE3D7);
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final rect = Rect.fromLTWH(x * cell, y * cell, cell, cell);
        canvas.drawRect(rect, (x + y).isEven ? light : dark);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
