import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../theme/app_theme.dart';
import '../../data/services/adaptive_photo_compressor_service.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';

class _PhotoSlot {
  final CompressedMediaResult? localMedia;
  final String url;
  final String? publicId;
  final String? blurHash;
  final int sizeBytes;
  final String? badgeText;

  const _PhotoSlot({
    this.localMedia,
    this.url = '',
    this.publicId,
    this.blurHash,
    this.sizeBytes = 0,
    this.badgeText,
  });
}

class SellerProductEditorScreen extends ConsumerStatefulWidget {
  final SellerProductModel? existingProduct;
  const SellerProductEditorScreen({super.key, this.existingProduct});

  @override
  ConsumerState<SellerProductEditorScreen> createState() =>
      _SellerProductEditorScreenState();
}

class _SellerProductEditorScreenState
    extends ConsumerState<SellerProductEditorScreen> {
  static const List<String> _categories = [
    'Single Origin',
    'House Blend',
    'Espresso',
    'Filter V60',
    'Alat Seduh',
    'Merchandise',
    'Bahan Kafe',
  ];
  static const List<int> _weightPresets = [100, 200, 250, 1000];
  static const List<String> _grindPresets = ['Biji Utuh', 'V60/Filter', 'Espresso'];

  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _origPriceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _originCtrl;
  late final TextEditingController _processCtrl;
  late final TextEditingController _roastCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _weightCtrl;

  final List<_PhotoSlot> _photos = [];
  String _category = 'Single Origin';
  String? _showcaseId;
  bool _hasVariants = false;
  final Set<int> _selWeights = {200, 250};
  final Set<String> _selGrinds = {'Biji Utuh', 'V60/Filter'};
  List<SellerVariantModel> _variants = [];
  bool _isPreorder = false;
  int _preorderDays = 2;
  bool _compressing = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existingProduct;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _priceCtrl = TextEditingController(text: '${e?.priceIdr ?? 125000}');
    _origPriceCtrl = TextEditingController(
      text: e?.originalPriceIdr != null ? '${e!.originalPriceIdr}' : '',
    );
    _stockCtrl = TextEditingController(text: '${e?.stockQty ?? 25}');
    _originCtrl = TextEditingController(text: e?.originRegion ?? 'Indonesia');
    _processCtrl = TextEditingController(text: e?.postHarvestProcess ?? 'Washed');
    _roastCtrl = TextEditingController(text: e?.roastLevel ?? 'Medium');
    _notesCtrl = TextEditingController(
      text: (e?.tastingNotes.isNotEmpty ?? false)
          ? e!.tastingNotes.join(', ')
          : 'Chocolate, Caramel, Citrus',
    );
    _weightCtrl = TextEditingController(text: '${e?.baseWeightGrams ?? 250}');
    _category = e?.category ?? 'Single Origin';
    _showcaseId = e?.showcaseId;
    _hasVariants = e?.hasVariants ?? false;
    _variants = List<SellerVariantModel>.from(e?.variants ?? const []);
    _isPreorder = e?.isPreorderFreshRoast ?? false;
    _preorderDays = e?.preorderDays ?? 2;
    if (e != null && e.primaryImageUrl.isNotEmpty) {
      _photos.add(_PhotoSlot(
        url: e.primaryImageUrl,
        publicId: e.primaryPublicId,
        blurHash: e.primaryBlurHash,
        sizeBytes: e.primarySizeBytes,
      ));
      for (final g in e.galleryUrls) {
        _photos.add(_PhotoSlot(url: g));
      }
    }
    if (_hasVariants && _variants.isEmpty) {
      _rebuildVariantMatrix();
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _origPriceCtrl.dispose();
    _stockCtrl.dispose();
    _originCtrl.dispose();
    _processCtrl.dispose();
    _roastCtrl.dispose();
    _notesCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  bool get _isCoffeeCategory =>
      _category == 'Single Origin' ||
      _category == 'House Blend' ||
      _category == 'Espresso' ||
      _category == 'Filter V60';

  void _rebuildVariantMatrix() {
    final basePrice = int.tryParse(_priceCtrl.text.trim()) ?? 125000;
    final weights = (_selWeights.toList()..sort());
    final grinds = _selGrinds.toList();
    final next = <SellerVariantModel>[];
    for (final w in weights) {
      for (final g in grinds) {
        final existing = _variants.where(
          (v) => v.weightGrams == w && v.grindOption == g,
        );
        final scaledPrice = existing.isNotEmpty
            ? existing.first.priceIdr
            : (basePrice * (w / 200)).round().clamp(1000, 99999999);
        next.add(SellerVariantModel(
          weightGrams: w,
          grindOption: g,
          variantLabel: '${w >= 1000 ? '1kg' : '${w}g'} • $g',
          priceIdr: scaledPrice,
          stockQty: existing.isNotEmpty ? existing.first.stockQty : 15,
          shippingWeightGrams: w + 30,
        ));
      }
    }
    setState(() => _variants = next);
  }

  Future<void> _pickAndCompressPhoto() async {
    if (_photos.length >= 6) return;
    final messenger = ScaffoldMessenger.of(context);
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _compressing = true);
    try {
      final raw = await picked.readAsBytes();
      final compressed = await AdaptivePhotoCompressorService.compressBytes(
        raw,
        SellerAssetBudget.productPhoto,
      );
      if (!mounted) return;
      setState(() {
        _photos.add(_PhotoSlot(
          localMedia: compressed,
          blurHash: compressed.blurHash,
          sizeBytes: compressed.compressedSizeBytes,
          badgeText: compressed.formattedBadge,
        ));
      });
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Kompresi foto gagal: $e')));
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _bulkFillVariants() async {
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (_) => _BulkFillVariantsDialog(initialPriceText: _priceCtrl.text),
    );
    if (result != null && mounted) {
      final (p, s) = result;
      setState(() {
        _variants = _variants
            .map((v) => v.copyWith(priceIdr: p.clamp(100, 99999999), stockQty: s.clamp(0, 99999)))
            .toList();
      });
    }
  }

  Future<void> _submit({required bool publish}) async {
    final title = _titleCtrl.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    if (title.length < 2) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Nama produk minimal 2 karakter.')),
      );
      return;
    }

    setState(() => _submitting = true);
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);

    final uploadedSlots = <_PhotoSlot>[];
    for (final slot in _photos) {
      if (slot.url.isNotEmpty) {
        uploadedSlots.add(slot);
      } else if (slot.localMedia != null) {
        final up = await ctrl.uploadIfLive(
          slot.localMedia,
          SellerAssetBudget.productPhoto,
        );
        uploadedSlots.add(_PhotoSlot(
          localMedia: slot.localMedia,
          url: up?.uploadedUrl ?? 'https://res.cloudinary.com/coffeelabs/image/upload/v1/coffeelabs/product_placeholder.webp',
          publicId: up?.publicId,
          blurHash: slot.blurHash,
          sizeBytes: slot.sizeBytes,
        ));
      }
    }

    final primary = uploadedSlots.isNotEmpty
        ? uploadedSlots.first
        : const _PhotoSlot(
            url: 'https://res.cloudinary.com/coffeelabs/image/upload/v1/coffeelabs/product_placeholder.webp',
            sizeBytes: 12000,
          );
    final galleryAssets = uploadedSlots.length > 1
        ? uploadedSlots
            .sublist(1)
            .asMap()
            .entries
            .map((e) => {
                  'url': e.value.url,
                  'public_id': e.value.publicId,
                  'blurhash': e.value.blurHash,
                  'size_bytes': e.value.sizeBytes,
                  'order': e.key + 1,
                })
            .toList()
        : const <Map<String, dynamic>>[];

    final basePrice = (int.tryParse(_priceCtrl.text.trim()) ?? 125000).clamp(100, 99999999);
    final baseStock = (int.tryParse(_stockCtrl.text.trim()) ?? 25).clamp(0, 99999);
    final baseWeight = (int.tryParse(_weightCtrl.text.trim()) ?? 250).clamp(10, 50000);
    final origPrice = int.tryParse(_origPriceCtrl.text.trim());
    final notes = _notesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final effMinPrice = _hasVariants && _variants.isNotEmpty
        ? _variants.map((v) => v.priceIdr).reduce((a, b) => a < b ? a : b)
        : basePrice;
    final effMaxPrice = _hasVariants && _variants.isNotEmpty
        ? _variants.map((v) => v.priceIdr).reduce((a, b) => a > b ? a : b)
        : basePrice;
    final totalStock = _hasVariants && _variants.isNotEmpty
        ? _variants.fold(0, (s, v) => s + v.stockQty)
        : baseStock;

    final optimistic = SellerProductModel(
      id: widget.existingProduct?.id ??
          'prod-${DateTime.now().millisecondsSinceEpoch}',
      showcaseId: _showcaseId,
      title: title,
      category: _category,
      originRegion: _originCtrl.text.trim(),
      postHarvestProcess: _processCtrl.text.trim(),
      roastLevel: _roastCtrl.text.trim(),
      tastingNotes: notes,
      description: _descCtrl.text.trim(),
      baseWeightGrams: baseWeight,
      priceIdr: effMinPrice,
      originalPriceIdr: origPrice,
      minPriceIdr: effMinPrice,
      maxPriceIdr: effMaxPrice,
      stockQty: totalStock,
      primaryImageUrl: primary.url,
      primaryBlurHash: primary.blurHash,
      primarySizeBytes: primary.sizeBytes,
      lifecycleStatus: publish ? (totalStock <= 0 ? 'OUT_OF_STOCK' : 'ACTIVE') : 'DRAFT',
      hasVariants: _hasVariants,
      variants: _hasVariants ? _variants : const [],
      isPreorderFreshRoast: _isPreorder,
      preorderDays: _preorderDays,
    );

    final ok = await ctrl.upsertProduct(
      existingId: widget.existingProduct?.id,
      optimisticModel: optimistic,
      apiPayload: {
        'title': title,
        'category': _category,
        'showcase_id': _showcaseId,
        'origin_region': _originCtrl.text.trim(),
        'altitude_masl': '1400 - 1700 MASL',
        'post_harvest_process': _processCtrl.text.trim(),
        'roast_level': _roastCtrl.text.trim(),
        'tasting_notes': notes,
        'description': _descCtrl.text.trim(),
        'base_weight_grams': baseWeight,
        'price_idr': basePrice,
        'original_price_idr': origPrice,
        'stock_qty': baseStock,
        'primary_image_url': primary.url,
        'primary_cloudinary_public_id': primary.publicId,
        'primary_image_blurhash': primary.blurHash,
        'primary_image_size_bytes': primary.sizeBytes,
        'gallery_assets': galleryAssets,
        'publish_immediately': publish,
        'has_variants': _hasVariants,
        'variant_axes': _hasVariants
            ? [
                {'name': 'Berat', 'options': _selWeights.toList()},
                {'name': 'Gilingan', 'options': _selGrinds.toList()},
              ]
            : const [],
        'variants': _hasVariants
            ? _variants.map((v) => v.toUpsertJson()).toList()
            : const [],
        'shipping_weight_grams': baseWeight,
        'is_preorder_fresh_roast': _isPreorder,
        'preorder_days': _preorderDays,
      },
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerStoreControllerProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.existingProduct == null ? 'Tambah Produk Baru' : 'Edit Produk',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          _SectionCard(
            title: 'Foto Produk (Kompresi WebP <= 90 KB)',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: i == 0
                                      ? const Color(0xFFC2410C)
                                      : const Color(0xFFECE2D6),
                                  width: i == 0 ? 1.8 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _photos[i].localMedia != null
                                  ? Image.memory(
                                      Uint8List.fromList(
                                          _photos[i].localMedia!.webpBytes),
                                      fit: BoxFit.cover,
                                    )
                                  : OptimizedCoffeeImage(
                                      imageUrlOrAsset: _photos[i].url,
                                      width: 78,
                                      height: 78,
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                onTap: () => setState(() => _photos.removeAt(i)),
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: const BoxDecoration(
                                    color: Colors.black87,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close,
                                      size: 13, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_photos[i].badgeText != null)
                          SizedBox(
                            width: 82,
                            child: Text(
                              _photos[i].badgeText!,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ),
                      ],
                    ),
                  if (_photos.length < 6)
                    InkWell(
                      onTap: _compressing ? null : _pickAndCompressPhoto,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF5EE),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primaryBrown),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_compressing)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              const Icon(Icons.add_a_photo_rounded,
                                  color: AppTheme.primaryBrown, size: 22),
                            const SizedBox(height: 4),
                            Text(
                              _compressing ? 'Kompres...' : 'Tambah (${_photos.length}/6)',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryBrown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Informasi Dasar & Kategori',
            children: [
              TextField(
                key: const Key('seller_product_title_input'),
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Produk',
                  hintText: 'Contoh: Bali Kintamani Natural 250g',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: _categories.map((cat) {
                  final sel = cat == _category;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: sel,
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              if (state.showcases.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _showcaseId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Etalase Toko',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(
                        'Semua Etalase',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final sc in state.showcases)
                      DropdownMenuItem(
                        value: sc.id,
                        child: Text(
                          sc.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => _showcaseId = v),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Produk',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          if (_isCoffeeCategory) ...[
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Atribut Biji Kopi',
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _originCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Origin',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _processCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Proses',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _roastCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Roast Level',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tasting Notes',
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
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Harga, Stok & Matriks Varian',
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Aktifkan Varian Berat × Gilingan',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('seller_variant_toggle'),
                    value: _hasVariants,
                    onChanged: (v) {
                      setState(() => _hasVariants = v);
                      if (v) _rebuildVariantMatrix();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!_hasVariants) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('seller_product_price_input'),
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga Jual (Rp)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const Key('seller_product_stock_input'),
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stok',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _origPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga Coret (Opsional)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Berat (gram)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: _weightPresets.map((w) {
                    final active = _selWeights.contains(w);
                    return FilterChip(
                      label: Text(w >= 1000 ? '1kg' : '${w}g'),
                      selected: active,
                      onSelected: (v) {
                        if (!v && _selWeights.length <= 1) return;
                        setState(() => v ? _selWeights.add(w) : _selWeights.remove(w));
                        _rebuildVariantMatrix();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: _grindPresets.map((g) {
                    final active = _selGrinds.contains(g);
                    return FilterChip(
                      label: Text(g),
                      selected: active,
                      onSelected: (v) {
                        if (!v && _selGrinds.length <= 1) return;
                        setState(() => v ? _selGrinds.add(g) : _selGrinds.remove(g));
                        _rebuildVariantMatrix();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_variants.length} kombinasi varian',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryBrown,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('seller_bulk_fill_variants_btn'),
                      onPressed: _bulkFillVariants,
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                      label: const Text(
                        'Terapkan Massal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                for (final v in _variants)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF5EE),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE7DDD3)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.variantLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Rp${v.priceIdr} • Stok ${v.stockQty}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC2410C),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pre-Order Fresh Roast (Sangrai Baru)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    value: _isPreorder,
                    onChanged: (v) => setState(() => _isPreorder = v),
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
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('seller_save_draft_btn'),
                  onPressed: _submitting ? null : () => _submit(publish: false),
                  child: const Text(
                    'Simpan Draf',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  key: const Key('seller_publish_product_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFC2410C),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _submitting ? null : () => _submit(publish: true),
                  child: Text(
                    _submitting ? 'Menyimpan...' : 'Tampilkan ke Marketplace',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _BulkFillVariantsDialog extends StatefulWidget {
  final String initialPriceText;
  const _BulkFillVariantsDialog({required this.initialPriceText});

  @override
  State<_BulkFillVariantsDialog> createState() =>
      _BulkFillVariantsDialogState();
}

class _BulkFillVariantsDialogState extends State<_BulkFillVariantsDialog> {
  late final TextEditingController _pCtrl;
  late final TextEditingController _sCtrl;

  @override
  void initState() {
    super.initState();
    _pCtrl = TextEditingController(text: widget.initialPriceText);
    _sCtrl = TextEditingController(text: '20');
  }

  @override
  void dispose() {
    _pCtrl.dispose();
    _sCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Terapkan Massal ke Varian'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _pCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga Semua Varian (Rp)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _sCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Stok Semua Varian',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final p = int.tryParse(_pCtrl.text.trim()) ?? 125000;
            final s = int.tryParse(_sCtrl.text.trim()) ?? 20;
            Navigator.pop(context, (p, s));
          },
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}
