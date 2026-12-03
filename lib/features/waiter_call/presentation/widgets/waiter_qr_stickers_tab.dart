import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../../theme/app_theme.dart';
import '../../../live_brew/data/live_brew_v2_api_service.dart';
import '../../../live_brew/domain/live_brew_mirror_models.dart';
import '../../../table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import '../../data/waiter_call_qr_exporter.dart';
import '../../domain/waiter_call_models.dart';

class WaiterQrStickersTab extends ConsumerStatefulWidget {
  const WaiterQrStickersTab({super.key});

  @override
  ConsumerState<WaiterQrStickersTab> createState() => _WaiterQrStickersTabState();
}

class _WaiterQrStickersTabState extends ConsumerState<WaiterQrStickersTab> {
  final GlobalKey _stickerBoundaryKey = GlobalKey();
  WaiterStickerTemplate _template = WaiterStickerTemplate.darkAcrylic;
  Color? _customAccentColor;
  String _layoutStyle = 'standar';
  String _headlinePreset = 'BUTUH WAITERS?';
  bool _roundedQrModules = false;
  bool _showZoneBadge = true;
  String _cafeName = 'Coffee Labs Slow Bar';
  String _cafeSlug = 'coffee-labs';
  List<CafeSeatModel> _seats = const [];
  CafeSeatModel? _selectedSeat;
  bool _loadingSeats = false;
  bool _exporting = false;

  static const List<Color> _accentSwatches = [
    Color(0xFFD4A373),
    Color(0xFF6F4E37),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  static const List<String> _headlinePresets = [
    'BUTUH WAITERS?',
    'PANGGIL BARISTA',
    'LAYANAN MEJA',
  ];

  static const CafeSeatModel _fallbackSeat = CafeSeatModel(
    id: 'preview-meja-01',
    storeId: 'preview-store',
    seatKind: CafeSeatKind.meja,
    seatLabel: 'Meja 01',
    seatSlug: 'meja-01',
    zoneArea: 'Indoor',
    capacityPersons: 2,
    numericFallbackCode: '000000',
    brandedUrl: 'https://brewingcoffee.vercel.app/call/coffee-labs/meja-01',
    deepLinkUrl: 'coffeelabs://livebrew/coffee-labs/meja-01',
  );

  @override
  void initState() {
    super.initState();
    _loadWorkspaceSeats();
  }

  Future<void> _loadWorkspaceSeats() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      setState(() {
        _seats = const [_fallbackSeat];
        _selectedSeat = _fallbackSeat;
      });
      return;
    }
    setState(() => _loadingSeats = true);
    try {
      final ws = await ref.read(liveBrewV2ApiProvider).getBusinessWorkspace();
      if (!mounted) return;
      final seatList = ws.seats.isNotEmpty ? ws.seats : const [_fallbackSeat];
      setState(() {
        _cafeName = ws.branding.cafeDisplayName;
        _cafeSlug = ws.branding.cafeSlug.isEmpty ? 'coffee-labs' : ws.branding.cafeSlug;
        _seats = seatList;
        _selectedSeat = seatList.first;
        _loadingSeats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _seats = const [_fallbackSeat];
        _selectedSeat = _fallbackSeat;
        _loadingSeats = false;
      });
    }
  }

  Future<void> _addQuickSeat() async {
    final ctrl = TextEditingController();
    final createdLabel = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Meja Baru'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Meja 05',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (createdLabel == null || createdLabel.isEmpty || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final seat = await ref
          .read(liveBrewV2ApiProvider)
          .createSeat(seatLabel: createdLabel, zoneArea: 'Indoor');
      if (!mounted) return;
      setState(() {
        _seats = [..._seats.where((s) => s.id != _fallbackSeat.id), seat];
        _selectedSeat = seat;
      });
      messenger.showSnackBar(
        SnackBar(content: Text('Meja "${seat.seatLabel}" berhasil dibuat!')),
      );
    } catch (_) {
      final slug = createdLabel
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      final localSeat = CafeSeatModel(
        id: 'local-$slug',
        storeId: 'local',
        seatKind: CafeSeatKind.meja,
        seatLabel: createdLabel,
        seatSlug: slug,
        zoneArea: 'Indoor',
        capacityPersons: 2,
        numericFallbackCode: '000001',
        brandedUrl: buildPublicWaiterCallUrl(_cafeSlug, slug),
        deepLinkUrl: 'coffeelabs://livebrew/$_cafeSlug/$slug',
      );
      setState(() {
        _seats = [..._seats, localSeat];
        _selectedSeat = localSeat;
      });
    }
  }

  Future<void> _exportPng() async {
    final seat = _selectedSeat ?? _fallbackSeat;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final msg = await WaiterCallQrExporter.saveStickerPngFromKey(
        _stickerBoundaryKey,
        seat.seatSlug,
      );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal ekspor PNG: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportPdf({required bool bulkA4}) async {
    final messenger = ScaffoldMessenger.of(context);
    final seat = _selectedSeat ?? _fallbackSeat;
    final specs = (bulkA4 ? _seats : [seat])
        .map(
          (s) => WaiterStickerPrintSpec(
            seatLabel: s.seatLabel,
            zoneArea: s.zoneArea,
            callUrl: buildPublicWaiterCallUrl(_cafeSlug, s.seatSlug),
          ),
        )
        .toList();
    setState(() => _exporting = true);
    try {
      await WaiterCallQrExporter.printPdf(
        cafeName: _cafeName,
        seats: specs,
        template: _template,
        bulkGridA4: bulkA4,
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal cetak PDF: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _printThermal() async {
    final messenger = ScaffoldMessenger.of(context);
    final seat = _selectedSeat ?? _fallbackSeat;
    final url = buildPublicWaiterCallUrl(_cafeSlug, seat.seatSlug);
    try {
      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!granted || !enabled) {
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Aktifkan Bluetooth & izin printer terlebih dahulu.')),
        );
        return;
      }
      final paired = await PrintBluetoothThermal.pairedBluetooths;
      if (!mounted) return;
      if (paired.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Belum ada printer thermal Bluetooth yang terpasang.')),
        );
        return;
      }
      final chosen = await showModalBottomSheet<BluetoothInfo>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Pilih Printer Thermal Bluetooth',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              for (final p in paired)
                ListTile(
                  leading: const Icon(Icons.print_rounded),
                  title: Text(p.name),
                  subtitle: Text(p.macAdress),
                  onTap: () => Navigator.pop(ctx, p),
                ),
            ],
          ),
        ),
      );
      if (chosen == null || !mounted) return;
      final ok = await WaiterCallQrExporter.printThermalQrSlip(
        macAddress: chosen.macAdress,
        cafeName: _cafeName,
        seatLabel: '${seat.seatLabel} (${seat.zoneArea})',
        callUrl: url,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok ? 'QR meja berhasil dicetak!' : 'Gagal terhubung ke printer.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Printer thermal gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final seat = _selectedSeat ?? _fallbackSeat;
    final callUrl = buildPublicWaiterCallUrl(_cafeSlug, seat.seatSlug);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 700;
        if (isTablet) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              key: const Key('waiter_qr_split_layout'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: KeyedSubtree(
                    key: const Key('waiter_qr_left_preview_pane'),
                    child: _buildQrPreviewPanel(
                      seat,
                      callUrl,
                      expandToFill: true,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 6,
                  child: ListView(
                    key: const Key('waiter_qr_right_controls_pane'),
                    padding: const EdgeInsets.only(bottom: 12),
                    children: [
                      _buildSeatSelectorSection(seat),
                      const SizedBox(height: 10),
                      _buildThemeCustomizationCard(),
                      const SizedBox(height: 10),
                      _buildExportActionsCard(),
                      const SizedBox(height: 10),
                      _buildStudio3In1Banner(context),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _buildSeatSelectorSection(seat),
            const SizedBox(height: 14),
            _buildQrPreviewPanel(seat, callUrl),
            const SizedBox(height: 14),
            _buildThemeCustomizationCard(),
            const SizedBox(height: 14),
            _buildExportActionsCard(),
            const SizedBox(height: 14),
            _buildStudio3In1Banner(context),
          ],
        );
      },
    );
  }

  Widget _buildQrPreviewPanel(
    CafeSeatModel seat,
    String callUrl, {
    bool expandToFill = false,
  }) {
    final activeAccent = _customAccentColor ?? _template.accentColor;
    final cardRadius = switch (_layoutStyle) {
      'mewah' => 28.0,
      'tegas' => 12.0,
      _ => 20.0,
    };

    final stickerPreview = RepaintBoundary(
      key: _stickerBoundaryKey,
      child: WaiterCallStickerWidget(
        cafeName: _cafeName,
        seatLabel: seat.seatLabel,
        zoneArea: seat.zoneArea,
        callUrl: callUrl,
        template: _template,
        customAccentColor: _customAccentColor,
        headlineText: _headlinePreset,
        showZoneBadge: _showZoneBadge,
        roundedQrModules: _roundedQrModules,
        cardRadius: cardRadius,
        showAccentFrame: _layoutStyle == 'tegas',
      ),
    );

    return Container(
      padding: EdgeInsets.all(expandToFill ? 14 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7D9C8)),
      ),
      child: Column(
        mainAxisSize: expandToFill ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: activeAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.qr_code_2_rounded,
                        size: 14, color: activeAccent),
                    const SizedBox(width: 5),
                    const Text(
                      'PREVIEW STIKER QR',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${seat.seatLabel} • ${_template.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (expandToFill)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: stickerPreview,
                  ),
                ),
              ),
            )
          else
            Center(child: stickerPreview),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFECE2D6)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    callUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Salin Link',
                  onPressed: () {
                    final messenger = ScaffoldMessenger.of(context);
                    Clipboard.setData(ClipboardData(text: callUrl));
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('URL Panggil Waiters disalin!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeatSelectorSection(CafeSeatModel seat) {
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
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pilih Meja untuk Stiker QR',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('waiter_add_seat_btn'),
                onPressed: _addQuickSeat,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(
                  'Tambah Meja',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (_loadingSeats)
            const LinearProgressIndicator(minHeight: 2)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: _seats.map((s) {
                final selected = s.id == seat.id;
                return ChoiceChip(
                  label: Text('${s.seatLabel} (${s.zoneArea})'),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedSeat = s),
                  selectedColor: AppTheme.primaryBrown,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.textDark,
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildThemeCustomizationCard() {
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
          const Text(
            'Tema Stiker / Tent-Card Meja',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: WaiterStickerTemplate.values.map((t) {
              final selected = t == _template;
              return ChoiceChip(
                label: Text(t.label),
                selected: selected,
                onSelected: (_) => setState(() {
                  _template = t;
                  _customAccentColor = null;
                }),
                selectedColor: const Color(0xFF2C1810),
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textDark,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Warna Aksen Stiker',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              if (_customAccentColor != null)
                TextButton(
                  onPressed: () => setState(() => _customAccentColor = null),
                  child: const Text('Reset Tema', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: _accentSwatches.map((color) {
              final selected =
                  (_customAccentColor ?? _template.accentColor).toARGB32() ==
                      color.toARGB32();
              return GestureDetector(
                onTap: () => setState(() => _customAccentColor = color),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? AppTheme.textDark
                          : const Color(0xFFD6CFC7),
                      width: selected ? 2.5 : 1,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.4),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                  child: selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: color.computeLuminance() > 0.55
                              ? AppTheme.textDark
                              : Colors.white,
                        )
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          const Text(
            'Desain Layout & Judul Kartu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Standar Tent-Card'),
                selected: _layoutStyle == 'standar',
                onSelected: (_) => setState(() => _layoutStyle = 'standar'),
              ),
              ChoiceChip(
                label: const Text('Mewah Rounded'),
                selected: _layoutStyle == 'mewah',
                onSelected: (_) => setState(() => _layoutStyle = 'mewah'),
              ),
              ChoiceChip(
                label: const Text('Border Tegas'),
                selected: _layoutStyle == 'tegas',
                onSelected: (_) => setState(() => _layoutStyle = 'tegas'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _headlinePresets.map((title) {
              final selected = _headlinePreset == title;
              return ChoiceChip(
                label: Text(title),
                selected: selected,
                onSelected: (_) => setState(() => _headlinePreset = title),
                selectedColor: const Color(0xFF0F766E),
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textDark,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: _roundedQrModules,
                    onChanged: (v) => setState(() => _roundedQrModules = v),
                  ),
                  const Text(
                    'QR Membulat',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: _showZoneBadge,
                    onChanged: (v) => setState(() => _showZoneBadge = v),
                  ),
                  const Text(
                    'Tampilkan Zona Meja',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExportActionsCard() {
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
          const Text(
            'Ekspor & Cetak Stiker QR',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                key: const Key('waiter_export_png_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onPressed: _exporting ? null : _exportPng,
                icon: const Icon(Icons.image_rounded, size: 17),
                label: const Text(
                  'Simpan PNG 300 DPI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OutlinedButton.icon(
                key: const Key('waiter_export_pdf_a6_btn'),
                onPressed:
                    _exporting ? null : () => _exportPdf(bulkA4: false),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                label: const Text(
                  'PDF A6 Meja Ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OutlinedButton.icon(
                key: const Key('waiter_export_pdf_a4_btn'),
                onPressed: _exporting ? null : () => _exportPdf(bulkA4: true),
                icon: const Icon(Icons.grid_view_rounded, size: 17),
                label: Text(
                  'Cetak Massal A4 (${_seats.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              OutlinedButton.icon(
                key: const Key('waiter_export_thermal_btn'),
                onPressed: _exporting ? null : _printThermal,
                icon: const Icon(Icons.print_rounded, size: 17),
                label: const Text(
                  'Thermal 58/80mm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudio3In1Banner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF99F6E4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.dashboard_customize_rounded,
              color: Color(0xFF0F766E), size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gabungkan dengan Live Brew & Google Review?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  'Cetak ketiga QR sekaligus dalam 1 kartu profesional.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('waiter_open_3in1_studio_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AllInOneTableQrStudioScreen(),
                ),
              );
            },
            child: const Text(
              'Studio 3-in-1',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
