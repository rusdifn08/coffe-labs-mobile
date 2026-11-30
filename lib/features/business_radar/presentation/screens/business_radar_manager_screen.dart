import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../../seller_store/data/services/adaptive_photo_compressor_service.dart';
import '../../../seller_store/domain/seller_store_models.dart';
import '../../domain/business_radar_models.dart';
import '../controllers/business_radar_controller.dart';
import '../widgets/business_radar_preview_sheet.dart';
import '../widgets/pin_location_picker_modal.dart';

class BusinessRadarManagerScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const BusinessRadarManagerScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<BusinessRadarManagerScreen> createState() =>
      _BusinessRadarManagerScreenState();
}

class _BusinessRadarManagerScreenState
    extends ConsumerState<BusinessRadarManagerScreen> {
  static const List<({String id, String label})> _categories = [
    (id: 'SPECIALTY_CAFE', label: 'Specialty Cafe'),
    (id: 'ROASTERY', label: 'Roastery'),
    (id: 'COFFEE_SHOP', label: 'Coffee Shop'),
    (id: 'BEAN_SELLER', label: 'Jual Biji'),
    (id: 'CAFE_RESTO', label: 'Cafe Resto'),
  ];

  static const List<String> _presetHighlights = [
    'Manual Brew V60',
    'In-House Roastery',
    'Jual Biji Kopi',
    'Wi-Fi Cepat / WFC',
    'Banyak Colokan',
    'Parkir Luas',
    'Outdoor Seating',
    'Mushola',
    'Live Brew QR',
  ];

  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Bandung');
  final _hoursCtrl =
      TextEditingController(text: 'Setiap Hari 08:00 - 22:00 WIB');
  final _googleUrlCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _igCtrl = TextEditingController();
  final _aboutCtrl = TextEditingController();

  bool _hydratedFromServer = false;
  bool _isPriorityActive = true;
  bool _enableCafe = true;
  bool _enableBeans = false;
  double _boostRadiusKm = 7.0;
  String _category = 'SPECIALTY_CAFE';
  double _lat = -6.9175;
  double _lng = 107.6191;
  String? _claimPlaceId;

  CompressedMediaResult? _logoMedia;
  String? _existingLogoUrl;
  String? _existingLogoPid;
  String? _existingLogoBlur;
  final List<_LocalRadarPhoto> _photos = [];
  final List<BusinessRadarFeaturedMenu> _menus = [];
  final Set<String> _highlights = {'Manual Brew V60', 'Wi-Fi Cepat / WFC'};
  final Set<String> _customHighlightPool = {};
  bool _compressing = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(businessRadarControllerProvider.notifier)
          .initialize(previewOnly: widget.previewOnly);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _hoursCtrl.dispose();
    _googleUrlCtrl.dispose();
    _promoCtrl.dispose();
    _waCtrl.dispose();
    _igCtrl.dispose();
    _aboutCtrl.dispose();
    super.dispose();
  }

  void _syncFromState(BusinessRadarState s) {
    if (_hydratedFromServer || s.listing == null) return;
    final l = s.listing!;
    _hydratedFromServer = true;
    _isPriorityActive = s.isPriorityActive;
    _enableCafe = l.enableCafeRadarPriority;
    _enableBeans = l.enableBeansRadarPriority;
    _boostRadiusKm = l.priorityBoostRadiusKm.clamp(5.0, 10.0);
    _category = l.category;
    _lat = l.latitude;
    _lng = l.longitude;
    _nameCtrl.text = l.name;
    _addressCtrl.text = l.fullAddress;
    if (l.cityKabupaten.isNotEmpty) _cityCtrl.text = l.cityKabupaten;
    _googleUrlCtrl.text = l.googleMapsUrl ?? '';
    _promoCtrl.text = l.appVisitorPromoText ?? '';
    _waCtrl.text = l.whatsappNumber ?? '';
    _igCtrl.text = l.instagramHandle ?? '';
    _aboutCtrl.text = l.descriptionAbout;
    _existingLogoUrl = l.logoUrl;
    _existingLogoPid = l.logoPublicId;
    _existingLogoBlur = l.logoBlurHash;
    _photos
      ..clear()
      ..addAll(l.galleryPhotos.map((g) => _LocalRadarPhoto(existing: g)));
    _menus
      ..clear()
      ..addAll(l.featuredMenus);
    if (l.highlightsTags.isNotEmpty) {
      _highlights
        ..clear()
        ..addAll(l.highlightsTags);
      for (final tag in l.highlightsTags) {
        if (!_presetHighlights.contains(tag)) {
          _customHighlightPool.add(tag);
        }
      }
    }
  }

  BusinessRadarListing _buildDraftListing() {
    final basePhotos = _photos
        .map(
          (p) =>
              p.existing ??
              BusinessRadarGalleryPhoto(
                url: p.media?.uploadedUrl ?? '',
                publicId: p.media?.publicId,
                blurhash: p.media?.blurHash,
                sizeBytes: p.media?.compressedSizeBytes ?? 0,
              ),
        )
        .where((g) => g.url.isNotEmpty)
        .toList();

    return BusinessRadarListing(
      placeId: ref.read(businessRadarControllerProvider).listing?.placeId ?? '',
      claimExistingPlaceId: _claimPlaceId,
      name: _nameCtrl.text.trim(),
      category: _category,
      latitude: _lat,
      longitude: _lng,
      fullAddress: _addressCtrl.text.trim(),
      cityKabupaten: _cityCtrl.text.trim().isEmpty
          ? 'Bandung'
          : _cityCtrl.text.trim(),
      isBusinessPriority: _isPriorityActive,
      enableCafeRadarPriority: _enableCafe,
      enableBeansRadarPriority: _enableBeans,
      priorityBoostRadiusKm: _boostRadiusKm.clamp(5.0, 10.0),
      logoUrl: _logoMedia?.uploadedUrl ?? _existingLogoUrl,
      logoPublicId: _logoMedia?.publicId ?? _existingLogoPid,
      logoBlurHash: _logoMedia?.blurHash ?? _existingLogoBlur,
      galleryPhotos: basePhotos,
      featuredMenus: List<BusinessRadarFeaturedMenu>.from(_menus),
      highlightsTags: _highlights.toList(),
      appVisitorPromoText:
          _promoCtrl.text.trim().isEmpty ? null : _promoCtrl.text.trim(),
      googleMapsUrl:
          _googleUrlCtrl.text.trim().isEmpty ? null : _googleUrlCtrl.text.trim(),
      whatsappNumber: _waCtrl.text.trim().isEmpty ? null : _waCtrl.text.trim(),
      instagramHandle: _igCtrl.text.trim().isEmpty ? null : _igCtrl.text.trim(),
      descriptionAbout: _aboutCtrl.text.trim(),
    );
  }

  Future<void> _pickLogo() async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _compressing = true);
    try {
      final raw = await picked.readAsBytes();
      final res = await AdaptivePhotoCompressorService.compressBytes(
        raw,
        SellerAssetBudget.storeLogo,
      );
      if (!mounted) return;
      setState(() => _logoMedia = res);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal kompres logo: $e')));
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _pickGalleryPhoto() async {
    if (_photos.length >= 5) return;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _compressing = true);
    try {
      final raw = await picked.readAsBytes();
      final res = await AdaptivePhotoCompressorService.compressBytes(
        raw,
        SellerAssetBudget.radarPhoto,
      );
      if (!mounted) return;
      setState(() => _photos.add(_LocalRadarPhoto(media: res)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal kompres foto: $e')));
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _openPinPicker() async {
    final picked = await PinLocationPickerModal.show(
      context,
      initialLat: _lat,
      initialLng: _lng,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lat = picked.latitude;
      _lng = picked.longitude;
    });
    await ref.read(businessRadarControllerProvider.notifier).checkNearbyClaim(
          latitude: picked.latitude,
          longitude: picked.longitude,
          name: _nameCtrl.text.trim(),
        );
  }

  Future<void> _openAddMenuDialog() async {
    final added = await showDialog<BusinessRadarFeaturedMenu>(
      context: context,
      builder: (_) => const _AddMenuDialog(),
    );
    if (added != null && mounted) {
      setState(() => _menus.add(added));
    }
  }

  Future<void> _openAddHighlightDialog() async {
    final tag = await showDialog<String>(
      context: context,
      builder: (_) => const _AddHighlightDialog(),
    );
    if (tag != null && tag.isNotEmpty && mounted) {
      setState(() {
        _customHighlightPool.add(tag);
        _highlights.add(tag);
      });
    }
  }

  Future<void> _saveAndActivate() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_nameCtrl.text.trim().length < 2) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nama kafe/roastery minimal 2 karakter.')),
      );
      return;
    }
    if (!_enableCafe && !_enableBeans) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu radar: Cafe Radar atau Beans Radar.'),
        ),
      );
      return;
    }

    final ctrl = ref.read(businessRadarControllerProvider.notifier);
    if (_logoMedia != null && _logoMedia!.uploadedUrl == null) {
      _logoMedia = await ctrl.uploadIfLive(_logoMedia, SellerAssetBudget.storeLogo);
    }
    for (var i = 0; i < _photos.length; i++) {
      final p = _photos[i];
      if (p.existing == null && p.media != null && p.media!.uploadedUrl == null) {
        final up = await ctrl.uploadIfLive(p.media, SellerAssetBudget.radarPhoto);
        if (up != null) _photos[i] = _LocalRadarPhoto(media: up);
      }
    }
    await ctrl.saveListing(_buildDraftListing());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BusinessRadarState>(businessRadarControllerProvider, (p, next) {
      if (next.lastNotice != null && next.lastNotice != p?.lastNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.lastNotice!)),
        );
        ref.read(businessRadarControllerProvider.notifier).clearNotice();
      }
    });

    final state = ref.watch(businessRadarControllerProvider);
    _syncFromState(state);

    final allHighlights = [..._presetHighlights, ..._customHighlightPool];

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pengaturan Radar',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            if (state.previewOnly)
              const Text(
                'Mode Pratinjau (Business Plan)',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              key: const Key('radar_preview_btn'),
              onPressed: () =>
                  BusinessRadarPreviewSheet.show(context, _buildDraftListing()),
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text('Pratinjau'),
            ),
          ),
        ],
      ),
      body: state.isLoading && state.listing == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _buildRoiHeader(state),
                const SizedBox(height: 12),
                _SectionCard(
                  title: '1. Penempatan & Radius Prioritas',
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '☕ Prioritas di Cafe Radar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          key: const Key('radar_cafe_switch'),
                          value: _enableCafe,
                          onChanged: (v) => setState(() => _enableCafe = v),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '🔥 Prioritas di Beans Radar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          key: const Key('radar_beans_switch'),
                          value: _enableBeans,
                          onChanged: (v) => setState(() => _enableBeans = v),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Radius Prioritas Utama',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${_boostRadiusKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF047857),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      key: const Key('radar_radius_slider'),
                      min: 5.0,
                      max: 10.0,
                      divisions: 10,
                      activeColor: const Color(0xFF059669),
                      value: _boostRadiusKm.clamp(5.0, 10.0),
                      label: '${_boostRadiusKm.toStringAsFixed(1)} km',
                      onChanged: (v) => setState(() => _boostRadiusKm = v),
                    ),
                    Text(
                      'Tampil di urutan teratas dengan badge ✓ Rekomendasi untuk user dalam radius ${_boostRadiusKm.toStringAsFixed(1)} km.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: '2. Identitas & Pin Lokasi Wajib',
                  children: [
                    TextField(
                      key: const Key('radar_name_field'),
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Kafe / Roastery *',
                        hintText: 'Mis. Kopi Senja Slow Bar & Roastery',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Kategori Utama',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories
                          .map(
                            (c) => ChoiceChip(
                              label: Text(c.label),
                              selected: _category == c.id,
                              onSelected: (_) => setState(() {
                                _category = c.id;
                                if (c.id == 'ROASTERY' || c.id == 'BEAN_SELLER') {
                                  _enableBeans = true;
                                }
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('radar_pick_pin_btn'),
                        onPressed: _openPinPicker,
                        icon: const Icon(Icons.location_on_outlined, size: 18),
                        label: Text(
                          'Titik Pin GPS: ${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)}',
                        ),
                      ),
                    ),
                    if (state.nearbyClaimCandidates.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _buildClaimBanner(state.nearbyClaimCandidates.first),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('radar_address_field'),
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Lengkap *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('radar_city_field'),
                      controller: _cityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kota / Kabupaten *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: '3. Media Visual WebP (Opsional)',
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _compressing ? null : _pickLogo,
                          icon: const Icon(Icons.account_circle_outlined, size: 17),
                          label: const Text('Logo WebP (≤35KB)'),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _compressing || _photos.length >= 5
                                  ? null
                                  : _pickGalleryPhoto,
                          icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                          label: Text('Foto Tempat (${_photos.length}/5 • ≤85KB)'),
                        ),
                      ],
                    ),
                    if (_logoMedia != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Logo: ${_logoMedia!.formattedBadge}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                    if (_photos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 68,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _photos.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final p = _photos[idx];
                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: p.media != null
                                      ? Image.memory(
                                          Uint8List.fromList(p.media!.webpBytes),
                                          width: 84,
                                          height: 68,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          width: 84,
                                          height: 68,
                                          color: AppTheme.bgCream,
                                          child: const Icon(Icons.photo_rounded),
                                        ),
                                ),
                                Positioned(
                                  right: 2,
                                  top: 2,
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _photos.removeAt(idx)),
                                    child: const CircleAvatar(
                                      radius: 10,
                                      backgroundColor: Colors.black54,
                                      child: Icon(
                                        Icons.close,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: '4. Menu Unggulan & Keunggulan (Opsional)',
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('radar_add_menu_btn'),
                          onPressed: _openAddMenuDialog,
                          icon: const Icon(Icons.restaurant_menu_rounded, size: 17),
                          label: const Text('+ Tambah Menu'),
                        ),
                        if (state.suggestedMenus.isNotEmpty)
                          OutlinedButton.icon(
                            key: const Key('radar_import_menu_btn'),
                            onPressed: () {
                              setState(() {
                                for (final m in state.suggestedMenus) {
                                  if (!_menus.any((x) => x.name == m.name)) {
                                    _menus.add(m);
                                  }
                                }
                              });
                            },
                            icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                            label: const Text('Impor POS/Roastery'),
                          ),
                      ],
                    ),
                    if (_menus.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      for (var i = 0; i < _menus.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_menus[i].name} • ${CurrencyFormatter.formatRp(_menus[i].priceIdr)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    setState(() => _menus.removeAt(i)),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const Divider(height: 20),
                    const Text(
                      'Keunggulan & Fasilitas',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in allHighlights)
                          FilterChip(
                            label: Text(tag),
                            selected: _highlights.contains(tag),
                            selectedColor: const Color(0xFFD1FAE5),
                            onSelected: (sel) {
                              setState(() {
                                if (sel) {
                                  _highlights.add(tag);
                                } else {
                                  _highlights.remove(tag);
                                }
                              });
                            },
                          ),
                        ActionChip(
                          key: const Key('radar_add_highlight_btn'),
                          avatar: const Icon(Icons.add, size: 15),
                          label: const Text('Tambah Tag'),
                          onPressed: _openAddHighlightDialog,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  title: '5. Jam Buka, Google Review & Promo App',
                  children: [
                    TextField(
                      controller: _hoursCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ringkasan Jam Operasional',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('radar_google_url_field'),
                      controller: _googleUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Link Google Maps / Review (Auto-Sync Rating)',
                        hintText: 'https://maps.app.goo.gl/...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('radar_promo_field'),
                      controller: _promoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Promo Khusus Pengguna App',
                        hintText: 'Mis. Diskon 10% Tunjukkan Coffee Labs!',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _waCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'WhatsApp',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _igCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Instagram',
                              hintText: '@kopisenja',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const Key('radar_save_activate_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: state.isSaving ? null : _saveAndActivate,
            icon: const Icon(Icons.radar_rounded, size: 19),
            label: Text(
              state.isSaving
                  ? 'Mengaktifkan Prioritas...'
                  : 'Simpan & Aktifkan Prioritas Radar',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoiHeader(BusinessRadarState state) {
    final roi = state.roi;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF065F46), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isPriorityActive
                          ? 'PRIORITAS RADAR: AKTIF'
                          : 'PRIORITAS RADAR: JEDA',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Badge ✓ Rekomendasi • Radius ${_boostRadiusKm.toStringAsFixed(1)} km',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                key: const Key('radar_active_toggle'),
                value: _isPriorityActive,
                onChanged: (v) {
                  setState(() => _isPriorityActive = v);
                  ref
                      .read(businessRadarControllerProvider.notifier)
                      .toggleActive(v);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _RoiStat(label: 'Tayang (30h)', value: '${roi.impressions30d}'),
              _RoiStat(label: 'Buka Detail', value: '${roi.detailClicks30d}'),
              _RoiStat(label: 'Klik Rute', value: '${roi.routeClicks30d}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClaimBanner(NearbyClaimCandidate c) {
    final selected = _claimPlaceId == c.placeId;
    return Container(
      key: const Key('radar_claim_banner'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF10B981)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ditemukan Lokasi Terdaftar (${c.distanceMeters.round()} m)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF065F46),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${c.name} (★ ${c.rating.toStringAsFixed(1)} • ${c.reviewsCount} ulasan)',
            style: const TextStyle(fontSize: 11.5),
          ),
          const SizedBox(height: 8),
          if (!c.alreadyClaimedByOther)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    selected ? AppTheme.primaryBrown : const Color(0xFF059669),
              ),
              onPressed: () {
                setState(() {
                  _claimPlaceId = selected ? null : c.placeId;
                  if (!selected) {
                    if (_nameCtrl.text.trim().isEmpty) _nameCtrl.text = c.name;
                    if (_addressCtrl.text.trim().isEmpty) {
                      _addressCtrl.text = c.fullAddress;
                    }
                    if (c.cityKabupaten.isNotEmpty) {
                      _cityCtrl.text = c.cityKabupaten;
                    }
                  }
                });
              },
              child: Text(
                selected
                    ? '✓ Diklaim & Upgrade ke Prioritas'
                    : 'Klaim & Upgrade ke Prioritas',
              ),
            )
          else
            const Text(
              'Lokasi ini sudah diklaim oleh pemilik bisnis lain.',
              style: TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
            ),
        ],
      ),
    );
  }
}

class _LocalRadarPhoto {
  final CompressedMediaResult? media;
  final BusinessRadarGalleryPhoto? existing;
  const _LocalRadarPhoto({this.media, this.existing});
}

class _RoiStat extends StatelessWidget {
  final String label;
  final String value;
  const _RoiStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _AddMenuDialog extends StatefulWidget {
  const _AddMenuDialog();

  @override
  State<_AddMenuDialog> createState() => _AddMenuDialogState();
}

class _AddMenuDialogState extends State<_AddMenuDialog> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '35000');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Menu Unggulan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('radar_menu_name_field'),
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama Menu / Biji Kopi',
              hintText: 'Mis. V60 Malabar Wine',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('radar_menu_price_field'),
            controller: _priceCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Harga (Rp)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('radar_menu_submit_btn'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF059669)),
          onPressed: () {
            final n = _nameCtrl.text.trim();
            if (n.isEmpty) return;
            final p = (int.tryParse(_priceCtrl.text.trim()) ?? 35000)
                .clamp(1000, 10000000);
            Navigator.of(context).pop(
              BusinessRadarFeaturedMenu(
                name: n,
                category: 'Unggulan',
                priceIdr: p,
                isBestSeller: true,
              ),
            );
          },
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}

class _AddHighlightDialog extends StatefulWidget {
  const _AddHighlightDialog();

  @override
  State<_AddHighlightDialog> createState() => _AddHighlightDialogState();
}

class _AddHighlightDialogState extends State<_AddHighlightDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Keunggulan'),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(
          labelText: 'Tag Fasilitas / Keunggulan',
          hintText: 'Mis. Roaster Probat P12',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final t = _ctrl.text.trim();
            if (t.isEmpty) return;
            Navigator.of(context).pop(t);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
