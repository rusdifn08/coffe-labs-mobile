import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../theme/app_theme.dart';
import '../../../live_brew/data/live_brew_v2_api_service.dart';
import '../../../live_brew/domain/live_brew_mirror_models.dart';
import '../../../live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import '../../../review_studio/presentation/controllers/review_studio_controller.dart';
import '../../../waiter_call/domain/waiter_call_models.dart';
import '../../data/cafe_qr_bundle_exporter.dart';
import '../../domain/cafe_qr_bundle_models.dart';
import '../widgets/cafe_qr_bundle_sticker.dart';

class CafeQrBundleStudioScreen extends ConsumerStatefulWidget {
  const CafeQrBundleStudioScreen({super.key});

  @override
  ConsumerState<CafeQrBundleStudioScreen> createState() =>
      _CafeQrBundleStudioScreenState();
}

class _CafeQrBundleStudioScreenState
    extends ConsumerState<CafeQrBundleStudioScreen> {
  final _previewKey = GlobalKey();
  final _reviewUrlCtrl = TextEditingController();
  final _cafeNameCtrl = TextEditingController(text: 'Caffee Labs');

  CafeQrBundleTheme _theme = CafeQrBundleTheme.presets.first;
  CafeQrBundleLayout _layout = CafeQrBundleLayout.tripleColumn;
  CafeSeatModel? _selectedSeat;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(liveBrewMirrorControllerProvider.notifier).bootstrapStudio();
      await ref.read(reviewStudioControllerProvider.notifier).loadSavedCards();
      final cards = ref.read(reviewStudioControllerProvider).savedCards;
      if (cards.isNotEmpty) {
        final url = (cards.first.trackedShortUrl?.trim().isNotEmpty ?? false)
            ? cards.first.trackedShortUrl!
            : cards.first.directReviewUrl;
        _reviewUrlCtrl.text = url;
        if (_cafeNameCtrl.text.trim() == 'Caffee Labs' &&
            cards.first.cafeDisplayName.trim().isNotEmpty) {
          _cafeNameCtrl.text = cards.first.cafeDisplayName.trim();
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        _reviewUrlCtrl.text =
            prefs.getString('cafe_qr_bundle_review_url_v1') ?? '';
      }
      final seats = ref.read(liveBrewMirrorControllerProvider).seats;
      if (seats.isNotEmpty) {
        setState(() => _selectedSeat = seats.first);
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _reviewUrlCtrl.dispose();
    _cafeNameCtrl.dispose();
    super.dispose();
  }

  CafeQrBundleSpec _buildSpec() {
    final seat = _selectedSeat;
    final cafeSlug = (ref.read(liveBrewMirrorControllerProvider).branding?.cafeSlug ??
            'caffee-labs')
        .trim()
        .toLowerCase();
    final seatSlug = (seat?.seatSlug ?? 'meja-01').trim().toLowerCase();
    final waiterUrl = buildPublicWaiterCallUrl(cafeSlug, seatSlug);
    final liveUrl = LiveBrewV2ApiService.normalizePublicShareUrl(
      seat?.brandedUrl ??
          '${LiveBrewV2ApiService.publicWebBaseUrl}/livebrew/$cafeSlug/$seatSlug',
    );
    final brandingName =
        ref.read(liveBrewMirrorControllerProvider).branding?.cafeDisplayName;
    return CafeQrBundleSpec(
      cafeName: _cafeNameCtrl.text.trim().isEmpty
          ? (brandingName?.trim().isNotEmpty == true
              ? brandingName!.trim()
              : 'Caffee Labs')
          : _cafeNameCtrl.text.trim(),
      seatLabel: seat?.seatLabel ?? 'Meja 01',
      zoneArea: seat?.zoneArea ?? 'Indoor',
      googleReviewUrl: _reviewUrlCtrl.text.trim(),
      waiterCallUrl: waiterUrl,
      liveBrewUrl: liveUrl,
      theme: _theme,
      layout: _layout,
    );
  }

  Future<void> _persistReviewUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'cafe_qr_bundle_review_url_v1',
      _reviewUrlCtrl.text.trim(),
    );
  }

  Future<void> _exportPng({required bool share}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _persistReviewUrl();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final bytes = await CafeQrBundleExporter.pngFromKey(_previewKey);
      if (share) {
        await CafeQrBundleExporter.sharePng(bytes, _buildSpec().cafeName);
      } else {
        await CafeQrBundleExporter.savePngToGallery(
          bytes,
          _selectedSeat?.seatSlug ?? 'meja-01',
        );
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Template QR gabungan disimpan ke galeri.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal ekspor: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printPdf() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _persistReviewUrl();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final png = await CafeQrBundleExporter.pngFromKey(_previewKey);
      final pdf = await CafeQrBundleExporter.buildPdfBytes(png);
      await CafeQrBundleExporter.printPdf(pdf);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal cetak: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lb = ref.watch(liveBrewMirrorControllerProvider);
    final seats = lb.seats;
    final spec = _buildSpec();

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Template QR Gabungan',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'Gabungkan QR Google Review, Panggil Waiters, dan Live Brew dalam 1 stiker meja profesional.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _cafeNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama Kafe di Stiker',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reviewUrlCtrl,
            decoration: const InputDecoration(
              labelText: 'URL Google Review',
              hintText: 'https://maps.app.goo.gl/... atau short link studio',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Pilih Meja (untuk Waiters + Live Brew)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<CafeSeatModel?>(
                isExpanded: true,
                value: _selectedSeat != null &&
                        seats.any((s) => s.id == _selectedSeat!.id)
                    ? seats.firstWhere((s) => s.id == _selectedSeat!.id)
                    : (seats.isEmpty ? null : seats.first),
                hint: const Text('Belum ada QR Meja'),
                items: [
                  for (final seat in seats)
                    DropdownMenuItem(
                      value: seat,
                      child: Text('${seat.seatLabel} • ${seat.zoneArea}'),
                    ),
                ],
                onChanged: seats.isEmpty
                    ? null
                    : (v) => setState(() => _selectedSeat = v),
              ),
            ),
          ),
          if (seats.isEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Tip: buat QR Meja dulu di Live Brew → tab QR Meja agar URL Live Brew & Waiters otomatis terisi.',
              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Tema & Palet Warna',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: CafeQrBundleTheme.presets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final t = CafeQrBundleTheme.presets[i];
                final selected = t.id == _theme.id;
                return ChoiceChip(
                  selected: selected,
                  label: Text(t.label),
                  avatar: CircleAvatar(
                    backgroundColor: t.accent,
                    radius: 8,
                  ),
                  onSelected: (_) => setState(() => _theme = t),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Gaya Layout',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final layout in CafeQrBundleLayout.values)
                ChoiceChip(
                  selected: _layout == layout,
                  label: Text(layout.label),
                  onSelected: (_) => setState(() => _layout = layout),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Pratinjau Cetak',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Center(
            child: RepaintBoundary(
              key: _previewKey,
              child: CafeQrBundleSticker(spec: spec),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _exportPng(share: false),
                  icon: const Icon(Icons.save_alt_rounded, size: 17),
                  label: const Text('Simpan PNG'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _exportPng(share: true),
                  icon: const Icon(Icons.ios_share_rounded, size: 17),
                  label: const Text('Bagikan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryBrown,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              onPressed: _busy ? null : _printPdf,
              icon: const Icon(Icons.print_rounded, size: 18),
              label: Text(
                _busy ? 'Memproses...' : 'Cetak Template A6',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
