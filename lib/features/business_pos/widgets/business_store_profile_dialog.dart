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
}) {
  return showDialog<BusinessStoreConfig?>(
    context: context,
    builder: (_) => _BusinessStoreProfileDialogContent(
      ref: ref,
      currentConfig: currentConfig,
    ),
  );
}

class _BusinessStoreProfileDialogContent extends StatefulWidget {
  final WidgetRef ref;
  final BusinessStoreConfig currentConfig;

  const _BusinessStoreProfileDialogContent({
    required this.ref,
    required this.currentConfig,
  });

  @override
  State<_BusinessStoreProfileDialogContent> createState() =>
      _BusinessStoreProfileDialogContentState();
}

class _BusinessStoreProfileDialogContentState
    extends State<_BusinessStoreProfileDialogContent> {
  late final TextEditingController nameController;
  late final TextEditingController taglineController;
  late final TextEditingController addressController;
  late final TextEditingController footerController;

  late String selectedLogoType;
  late String customLogoUrl;
  Uint8List? rawUploadedBytes;
  bool removeBackground = true;
  double bgTolerance = 42.0;
  bool isProcessingLogo = false;
  bool isSaving = false;
  String? statusBanner;

  static const _logoOptions = [
    {'type': 'flame_bean', 'label': 'Roast Flame & Bean'},
    {'type': 'royal_portafilter', 'label': 'Royal Portafilter'},
    {'type': 'v60_dripper', 'label': 'V60 Dripper'},
    {'type': 'botanical_leaf', 'label': 'Arabica Branch'},
    {'type': 'geometric_cup', 'label': 'Hexagon Espresso'},
    {'type': 'steaming_pitcher', 'label': 'Barista Pitcher'},
    {'type': 'roaster_drum', 'label': 'Craft Roaster'},
    {'type': 'chemist_chemex', 'label': 'Pour Carafe'},
  ];

  @override
  void initState() {
    super.initState();
    final ent = widget.ref.read(businessEnterpriseProvider).settings;
    nameController =
        TextEditingController(text: widget.currentConfig.storeName);
    taglineController =
        TextEditingController(text: widget.currentConfig.storeTagline);
    addressController = TextEditingController(text: ent.storeAddress);
    footerController = TextEditingController(text: ent.receiptFooter);
    selectedLogoType = widget.currentConfig.logoIconType;
    customLogoUrl = widget.currentConfig.customLogoUrl;
  }

  @override
  void dispose() {
    nameController.dispose();
    taglineController.dispose();
    addressController.dispose();
    footerController.dispose();
    super.dispose();
  }

  Future<void> runBgProcess(Uint8List source) async {
    setState(() {
      isProcessingLogo = true;
      statusBanner = removeBackground
          ? 'Menghapus latar belakang...'
          : 'Memproses foto logo toko...';
    });
    try {
      final res = await StoreLogoBgRemoverService.processLogoBytes(
        source,
        removeBackground: removeBackground,
        tolerance: bgTolerance.round(),
      );
      if (!mounted) return;
      setState(() {
        customLogoUrl = res.dataUri;
        isProcessingLogo = false;
        statusBanner = removeBackground
            ? (res.backgroundRemoved
                ? 'Background berhasil dihapus (${res.width}×${res.height}px)'
                : 'Foto sudah transparan (${res.width}×${res.height}px)')
            : 'Foto profil toko siap digunakan (${res.width}×${res.height}px)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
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
      if (!mounted) return;
      setState(() {
        isProcessingLogo = false;
        statusBanner = 'Tidak dapat membuka foto: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportsCamera = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final previewConfig = widget.currentConfig.copyWith(
      logoIconType: selectedLogoType,
      customLogoUrl: customLogoUrl,
    );
    final ref = widget.ref;
    final currentConfig = widget.currentConfig;
    final ent = ref.read(businessEnterpriseProvider).settings;
    final dialogCtx = context;
    void setDialogState(VoidCallback fn) {
      if (mounted) setState(fn);
    }
    const logoOptions = _logoOptions;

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
                                      Tooltip(
                                        message: customLogoUrl.isEmpty
                                            ? 'Upload Foto Toko'
                                            : 'Ganti Foto Toko',
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: ElevatedButton(
                                            key: const Key('profile_upload_photo_btn'),
                                            onPressed: isProcessingLogo
                                                ? null
                                                : () => pickFrom(ImageSource.gallery),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  BusinessTheme.espressoPrimary,
                                              foregroundColor: Colors.white,
                                              padding: EdgeInsets.zero,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            child: const Icon(
                                              CupertinoIcons.photo_on_rectangle,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (supportsCamera)
                                        Tooltip(
                                          message: 'Ambil Foto Kamera',
                                          child: SizedBox(
                                            width: 44,
                                            height: 44,
                                            child: OutlinedButton(
                                              key: const Key('profile_camera_photo_btn'),
                                              onPressed: isProcessingLogo
                                                  ? null
                                                  : () => pickFrom(ImageSource.camera),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    BusinessTheme.espressoPrimary,
                                                side: const BorderSide(
                                                  color: BusinessTheme
                                                      .borderHighlighted,
                                                ),
                                                padding: EdgeInsets.zero,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              child: const Icon(
                                                CupertinoIcons.camera_fill,
                                                size: 19,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (customLogoUrl.isNotEmpty)
                                        Tooltip(
                                          message: 'Reset ke Emblem Vektor',
                                          child: SizedBox(
                                            width: 44,
                                            height: 44,
                                            child: OutlinedButton(
                                              key: const Key('profile_reset_photo_btn'),
                                              onPressed: isProcessingLogo
                                                  ? null
                                                  : () => setDialogState(() {
                                                        customLogoUrl = '';
                                                        rawUploadedBytes = null;
                                                        statusBanner =
                                                            'Dikembalikan ke emblem vektor toko.';
                                                      }),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    BusinessTheme.statusDanger,
                                                side: BorderSide(
                                                  color: BusinessTheme.statusDanger
                                                      .withValues(alpha: 0.35),
                                                ),
                                                padding: EdgeInsets.zero,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              child: const Icon(
                                                CupertinoIcons.arrow_uturn_left,
                                                size: 18,
                                              ),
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
                            key: const Key('profile_remove_bg_switch'),
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeTrackColor: BusinessTheme.statusSuccess,
                            title: const Text(
                              'Remove Background',
                              style: TextStyle(
                                color: BusinessTheme.textLight,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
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
                                'Toleransi',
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
                      return Tooltip(
                        message: opt['label']!,
                        child: InkWell(
                          key: Key('profile_emblem_$type'),
                          onTap: () => setDialogState(() {
                            selectedLogoType = type;
                            customLogoUrl = '';
                            rawUploadedBytes = null;
                            statusBanner = null;
                          }),
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? BusinessTheme.goldAccent
                                      .withValues(alpha: 0.16)
                                  : BusinessTheme.bgDark,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? BusinessTheme.goldAccent
                                    : BusinessTheme.borderSubtle,
                                width: isSelected ? 2.0 : 1.0,
                              ),
                            ),
                            child: BusinessSvgIcon.cafeEmblem(
                              logoType: type,
                              size: 40,
                            ),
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
              key: const Key('profile_save_btn'),
              onPressed: (isProcessingLogo || isSaving)
                  ? null
                  : () async {
                      final newName = nameController.text.trim();
                      final newTagline = taglineController.text.trim();
                      final newAddress = addressController.text.trim();
                      final newFooter = footerController.text.trim();
                      if (newName.isEmpty) return;

                      final oldName = currentConfig.storeName.trim();
                      final liveBrandSlug =
                          ref.read(liveBrewMirrorProvider).branding?.cafeSlug.trim() ??
                              '';
                      final rawOldSlug = currentConfig.cafeSlug.trim().isNotEmpty
                          ? currentConfig.cafeSlug.trim()
                          : (liveBrandSlug.length >= 2 &&
                                  !liveBrandSlug.toLowerCase().contains('bisnis123')
                              ? liveBrandSlug
                              : sanitizeTableSlug(oldName));
                      final existingSlug = sanitizeTableSlug(rawOldSlug);
                      final proposedNewSlug = sanitizeTableSlug(newName);
                      final willLinkChange =
                          newName.toLowerCase() != oldName.toLowerCase() &&
                              proposedNewSlug != existingSlug;

                      var chosenSlug = existingSlug;
                      if (willLinkChange) {
                        final decision = await showDialog<String>(
                          context: dialogCtx,
                          barrierDismissible: false,
                          builder: (warnCtx) => AlertDialog(
                            key: const Key('profile_link_change_dialog'),
                            backgroundColor: BusinessTheme.cardElevated,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: const Row(
                              children: [
                                Icon(
                                  Icons.link_rounded,
                                  color: BusinessTheme.goldAccent,
                                  size: 22,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Perubahan Nama Kafe & Link QR',
                                    style: TextStyle(
                                      color: BusinessTheme.textLight,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mengubah nama kafe menjadi "$newName" akan memengaruhi nama kafe di Live Brew, Waiters Call, dan QR 3-in-1 serta dapat mengubah URL QR cetak Anda.',
                                  style: const TextStyle(
                                    color: BusinessTheme.textSecondary,
                                    fontSize: 12.5,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: BusinessTheme.bgDark,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: BusinessTheme.borderSubtle,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Link Tetap (QR lama tetap jalan):',
                                        style: const TextStyle(
                                          color: BusinessTheme.textMuted,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'brewingcoffee.vercel.app/.../$existingSlug/...',
                                        style: const TextStyle(
                                          color: BusinessTheme.espressoPrimary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Re-Link & Save (Link QR diperbarui):',
                                        style: TextStyle(
                                          color: BusinessTheme.textMuted,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'brewingcoffee.vercel.app/.../$proposedNewSlug/...',
                                        style: const TextStyle(
                                          color: Color(0xFF0F766E),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(warnCtx),
                                child: const Text(
                                  'Batal',
                                  style:
                                      TextStyle(color: BusinessTheme.textMuted),
                                ),
                              ),
                              OutlinedButton(
                                key: const Key('profile_confirm_keep_link_btn'),
                                onPressed: () =>
                                    Navigator.pop(warnCtx, 'keep_link'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      BusinessTheme.espressoPrimary,
                                  side: const BorderSide(
                                    color: BusinessTheme.borderHighlighted,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Link Tetap',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              ElevatedButton(
                                key: const Key('profile_confirm_relink_btn'),
                                onPressed: () =>
                                    Navigator.pop(warnCtx, 'relink'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      BusinessTheme.espressoPrimary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Re-Link & Save',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (decision == null || !dialogCtx.mounted) return;
                        chosenSlug =
                            decision == 'keep_link' ? existingSlug : proposedNewSlug;
                      } else {
                        chosenSlug = proposedNewSlug;
                      }

                      if (!dialogCtx.mounted) return;
                      setDialogState(() {
                        isSaving = true;
                        statusBanner = 'Menyimpan profil toko...';
                      });
                      final savedResult =
                          await BusinessPosApiService.updateStoreConfig({
                        'store_name': newName,
                        'cafe_slug': chosenSlug,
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
                      await ref
                          .read(liveBrewMirrorProvider.notifier)
                          .syncStoreIdentity(
                            cafeDisplayName: newName,
                            cafeSlug: chosenSlug,
                            logoUrl: customLogoUrl,
                          );
                      ref.read(reviewStudioProvider.notifier).syncStoreName(newName);
                      await ref
                          .read(tableQrSuiteProvider.notifier)
                          .applyStoreProfileIdentity(
                            cafeDisplayName: newName,
                            cafeSlug: chosenSlug,
                          );
                      if (dialogCtx.mounted) {
                        Navigator.pop(dialogCtx, savedResult);
                      }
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
              child: Text(
                isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
  }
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
