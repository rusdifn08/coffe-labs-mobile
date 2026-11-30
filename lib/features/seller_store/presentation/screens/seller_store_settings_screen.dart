import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../theme/app_theme.dart';
import '../../data/services/adaptive_photo_compressor_service.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';

class SellerStoreSettingsScreen extends ConsumerStatefulWidget {
  const SellerStoreSettingsScreen({super.key});

  @override
  ConsumerState<SellerStoreSettingsScreen> createState() =>
      _SellerStoreSettingsScreenState();
}

class _SellerStoreSettingsScreenState
    extends ConsumerState<SellerStoreSettingsScreen> {
  static const List<String> _allCouriers = [
    'JNE',
    'JNT',
    'SICEPAT',
    'ANTERAJA',
    'GOSEND_INSTANT',
    'SELF_PICKUP',
  ];

  late SellerStoreProfile _draft;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _vacCtrl;
  late final TextEditingController _chatCtrl;
  late final TextEditingController _bankCtrl;
  late final TextEditingController _acctCtrl;

  CompressedMediaResult? _newLogo;
  CompressedMediaResult? _newBanner;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(sellerStoreControllerProvider).store ??
        const SellerStoreProfile(storeName: 'Toko Coffee Labs', cityOrigin: 'Jakarta');
    _nameCtrl = TextEditingController(text: _draft.storeName);
    _cityCtrl = TextEditingController(text: _draft.cityOrigin);
    _addrCtrl = TextEditingController(text: _draft.pickupAddress);
    _descCtrl = TextEditingController(text: _draft.storeDescription);
    _vacCtrl = TextEditingController(text: _draft.vacationNoticeText);
    _chatCtrl = TextEditingController(text: _draft.chatAutoReplyMessage);
    _bankCtrl = TextEditingController(text: _draft.payoutBankName ?? '');
    _acctCtrl = TextEditingController(text: _draft.payoutAccountNumber ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _addrCtrl.dispose();
    _descCtrl.dispose();
    _vacCtrl.dispose();
    _chatCtrl.dispose();
    _bankCtrl.dispose();
    _acctCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickMedia(SellerAssetBudget budget) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    try {
      final raw = await picked.readAsBytes();
      final res = await AdaptivePhotoCompressorService.compressBytes(raw, budget);
      if (!mounted) return;
      setState(() {
        if (budget == SellerAssetBudget.storeLogo) {
          _newLogo = res;
        } else {
          _newBanner = res;
        }
      });
      messenger.showSnackBar(SnackBar(content: Text(res.formattedBadge)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Kompresi gagal: $e')));
    }
  }

  Future<void> _save() async {
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);

    final upLogo = await ctrl.uploadIfLive(_newLogo, SellerAssetBudget.storeLogo);
    final upBanner =
        await ctrl.uploadIfLive(_newBanner, SellerAssetBudget.storeBanner);

    final next = _draft.copyWith(
      storeName: _nameCtrl.text.trim().isEmpty ? _draft.storeName : _nameCtrl.text.trim(),
      cityOrigin: _cityCtrl.text.trim().isEmpty ? _draft.cityOrigin : _cityCtrl.text.trim(),
      pickupAddress: _addrCtrl.text.trim(),
      storeDescription: _descCtrl.text.trim(),
      vacationNoticeText: _vacCtrl.text.trim(),
      chatAutoReplyMessage: _chatCtrl.text.trim(),
      payoutBankName: _bankCtrl.text.trim(),
      payoutAccountNumber: _acctCtrl.text.trim(),
      logoUrl: upLogo?.uploadedUrl ?? _draft.logoUrl,
      logoPublicId: upLogo?.publicId ?? _draft.logoPublicId,
      logoBlurHash: upLogo?.blurHash ?? _draft.logoBlurHash,
      logoSizeBytes: upLogo?.compressedSizeBytes ?? _draft.logoSizeBytes,
      bannerUrl: upBanner?.uploadedUrl ?? _draft.bannerUrl,
      bannerPublicId: upBanner?.publicId ?? _draft.bannerPublicId,
      bannerBlurHash: upBanner?.blurHash ?? _draft.bannerBlurHash,
      bannerSizeBytes: upBanner?.compressedSizeBytes ?? _draft.bannerSizeBytes,
    );

    final ok = await ctrl.saveSettings(next);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pengaturan Toko Lengkap',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECE2D6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Profil & Identitas Toko',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickMedia(SellerAssetBudget.storeLogo),
                      icon: const Icon(Icons.store_rounded, size: 16),
                      label: Text(
                        _newLogo == null ? 'Logo Toko (<=35 KB)' : 'Logo Terkompres!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickMedia(SellerAssetBudget.storeBanner),
                      icon: const Icon(Icons.panorama_rounded, size: 16),
                      label: Text(
                        _newBanner == null
                            ? 'Banner Toko (<=80 KB)'
                            : 'Banner Terkompres!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (_newLogo != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            Uint8List.fromList(_newLogo!.webpBytes),
                            width: 34,
                            height: 34,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _newLogo!.formattedBadge,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Toko',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Toko',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECE2D6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mode Toko Libur (Vacation)',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Switch.adaptive(
                      key: const Key('seller_vacation_switch'),
                      value: _draft.isVacationMode,
                      onChanged: (v) => setState(
                        () => _draft = _draft.copyWith(isVacationMode: v),
                      ),
                    ),
                  ],
                ),
                if (_draft.isVacationMode) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _vacCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Pesan Pemberitahuan Libur',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
                const Divider(height: 22),
                const Text(
                  'Jasa Kirim & Alamat Pick-Up',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _cityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kota Asal',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addrCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap Pick-Up',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: _allCouriers.map((c) {
                    final active = _draft.enabledCouriers.contains(c);
                    return FilterChip(
                      label: Text(c),
                      selected: active,
                      onSelected: (v) {
                        final list = [..._draft.enabledCouriers];
                        if (v) {
                          if (!list.contains(c)) list.add(c);
                        } else if (list.length > 1) {
                          list.remove(c);
                        }
                        setState(() => _draft = _draft.copyWith(enabledCouriers: list));
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECE2D6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Asisten Chat Auto-Reply',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Switch.adaptive(
                      value: _draft.chatAutoReplyEnabled,
                      onChanged: (v) => setState(
                        () => _draft = _draft.copyWith(chatAutoReplyEnabled: v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _chatCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Pesan Sambutan Otomatis',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bankCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Bank Pencairan',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _acctCtrl,
                        decoration: const InputDecoration(
                          labelText: 'No. Rekening',
                          border: OutlineInputBorder(),
                          isDense: true,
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const Key('seller_save_settings_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded, size: 18),
            label: Text(
              _saving ? 'Menyimpan...' : 'Simpan Pengaturan Toko',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
