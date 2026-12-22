import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../data/roastery_catalog.dart';
import '../../../../shared/design_system/atoms/coffee_bean_icon.dart';
import '../../../../theme/app_theme.dart';
import '../../../bean_scanner/models/resolved_coffee_bean.dart';
import '../../../bean_scanner/widgets/smart_bean_camera_popup_modal.dart';

class _CatalogBeanEntry {
  final String beanName;
  final String roasteryName;
  final String origin;
  final String process;
  final String roastLevel;
  final String variety;
  final String tastingNotes;

  const _CatalogBeanEntry({
    required this.beanName,
    required this.roasteryName,
    required this.origin,
    required this.process,
    required this.roastLevel,
    required this.variety,
    required this.tastingNotes,
  });

  Map<String, dynamic> toSnapshotMap() => {
        'name': beanName,
        'roastery': roasteryName,
        'origin': origin,
        'process': process,
        'roast_level': roastLevel,
        'variety': variety,
        'tasting_notes': tastingNotes
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'source': 'ROASTERY_CATALOG',
      };
}

/// 3-Mode Coffee Bean Picker for Live Brew:
/// 1) 📷 1-Tap Camera OCR Scanner (`SmartBeanCameraPopupModal`)
/// 2) 🔍 Searchable Roastery Catalog + Process Filter
/// 3) ✏️ Quick 4-Field Manual Input
class SmartBeanQuickSelectorSheet extends StatefulWidget {
  final Map<String, dynamic>? initialBean;
  final int initialTab;

  const SmartBeanQuickSelectorSheet({
    super.key,
    this.initialBean,
    this.initialTab = 0,
  });

  static Map<String, dynamic> resolvedBeanToMap(ResolvedCoffeeBean bean) {
    return {
      'name': bean.beanName,
      'roastery': bean.roasteryName,
      'origin': bean.origin,
      'process': bean.process,
      'roast_level': bean.roastLevel,
      'variety': bean.variety,
      'tasting_notes': bean.tastingNotes,
      'recommended_temp_c': bean.recommendedWaterTempC,
      'source': 'CAMERA_OCR',
    };
  }

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    Map<String, dynamic>? initialBean,
    int initialTab = 0,
  }) {
    final screenW = MediaQuery.of(context).size.width;
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(maxWidth: math.min(screenW, 1020)),
      builder: (_) => SmartBeanQuickSelectorSheet(
        initialBean: initialBean,
        initialTab: initialTab,
      ),
    );
  }

  @override
  State<SmartBeanQuickSelectorSheet> createState() =>
      _SmartBeanQuickSelectorSheetState();
}

class _SmartBeanQuickSelectorSheetState
    extends State<SmartBeanQuickSelectorSheet>
    with SingleTickerProviderStateMixin {
  static const List<String> _processes = [
    'Semua',
    'Washed',
    'Natural',
    'Wine',
    'Honey',
    'Anaerobic',
  ];

  late final TabController _tabCtrl;
  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roasteryCtrl;
  late final TextEditingController _originProcessCtrl;
  late final TextEditingController _notesCtrl;

  Timer? _debounce;
  String _query = '';
  String _selectedProcess = 'Semua';
  late final List<_CatalogBeanEntry> _catalogEntries;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    final b = widget.initialBean ?? const <String, dynamic>{};
    _nameCtrl = TextEditingController(text: (b['name'] ?? '').toString());
    _roasteryCtrl =
        TextEditingController(text: (b['roastery'] ?? '').toString());
    final origin = (b['origin'] ?? '').toString();
    final proc = (b['process'] ?? '').toString();
    _originProcessCtrl = TextEditingController(
      text: [origin, proc].where((e) => e.trim().isNotEmpty).join(' • '),
    );
    final rawNotes = b['tasting_notes'];
    _notesCtrl = TextEditingController(
      text: rawNotes is List
          ? rawNotes.join(', ')
          : (rawNotes ?? '').toString(),
    );

    final list = <_CatalogBeanEntry>[];
    for (final roastery in RoasteryCatalog.list) {
      if (roastery.lineups.isEmpty) {
        list.add(
          _CatalogBeanEntry(
            beanName: roastery.specialties.isNotEmpty
                ? roastery.specialties
                : '${roastery.name} House Blend',
            roasteryName: roastery.name,
            origin: roastery.location,
            process: 'Washed / Natural',
            roastLevel: 'Medium',
            variety: 'Arabika Specialty',
            tastingNotes: 'Caramel, Floral, Dark Cocoa',
          ),
        );
      } else {
        for (final item in roastery.lineups) {
          list.add(
            _CatalogBeanEntry(
              beanName: item.name,
              roasteryName: roastery.name,
              origin: item.origin,
              process: item.process,
              roastLevel: item.roastProfile,
              variety: item.variety,
              tastingNotes: item.tastingNotes,
            ),
          );
        }
      }
    }
    _catalogEntries = list;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _roasteryCtrl.dispose();
    _originProcessCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchOcrCamera() async {
    final resolved = await SmartBeanCameraPopupModal.scanForBean(context);
    if (!mounted || resolved == null) return;
    Navigator.of(context).pop(
      SmartBeanQuickSelectorSheet.resolvedBeanToMap(resolved),
    );
  }

  List<_CatalogBeanEntry> get _filteredCatalog {
    return _catalogEntries.where((entry) {
      if (_selectedProcess != 'Semua' &&
          !entry.process.toLowerCase().contains(_selectedProcess.toLowerCase())) {
        return false;
      }
      if (_query.isNotEmpty) {
        final hay =
            '${entry.beanName} ${entry.roasteryName} ${entry.origin} ${entry.process} ${entry.tastingNotes}'
                .toLowerCase();
        if (!hay.contains(_query)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderWarm,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Biji Kopi Live Brew',
                        style: TextStyle(
                          color: AppTheme.textDark,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Scan kemasan via OCR AI, cari katalog roastery, atau isi manual',
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: TabBar(
              controller: _tabCtrl,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppTheme.primaryBrown,
                borderRadius: BorderRadius.circular(9),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textDark,
              labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              tabs: const [
                Tab(height: 34, text: '📷 Scan OCR'),
                Tab(height: 34, text: '🔍 Katalog'),
                Tab(height: 34, text: '✏️ Manual'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildOcrTab(),
                _buildCatalogTab(),
                _buildManualTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOcrTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  color: AppTheme.primaryBrown,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Scan Kemasan Kopi (< 3 Detik)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Arahkan kamera ke label kemasan kopi. AI membaca Roastery, Nama Kopi, Origin, Proses & Tasting Notes lalu menyiarkannya langsung ke pelanggan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _launchOcrCamera,
                  icon: const Icon(Icons.camera_alt_rounded, size: 19),
                  label: const Text(
                    'Buka Kamera OCR Kemasan',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogTab() {
    final entries = _filteredCatalog;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 120), () {
                if (mounted) setState(() => _query = v.trim().toLowerCase());
              });
            },
            style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Cari nama kopi, roastery, origin, notes...',
              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(
                CupertinoIcons.search,
                size: 17,
                color: AppTheme.primaryBrown,
              ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppTheme.borderWarm),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppTheme.primaryBrown, width: 1.4),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 32,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _processes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final p = _processes[idx];
              final sel = _selectedProcess == p;
              return ChoiceChip(
                label: Text(
                  p,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: sel ? Colors.white : AppTheme.textDark,
                  ),
                ),
                selected: sel,
                showCheckmark: false,
                backgroundColor: Colors.white,
                selectedColor: AppTheme.primaryBrown,
                side: BorderSide(color: sel ? AppTheme.primaryBrown : AppTheme.borderWarm),
                onSelected: (_) => setState(() => _selectedProcess = p),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: entries.isEmpty
              ? const Center(
                  child: Text(
                    'Biji kopi tidak ditemukan di katalog.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final crossAxisCount = w >= 840 ? 4 : (w >= 540 ? 3 : 2);
                    final currentName = (widget.initialBean?['name'] ?? '')
                        .toString()
                        .trim()
                        .toLowerCase();
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 11,
                        crossAxisSpacing: 11,
                        mainAxisExtent: w >= 540 ? 196 : 206,
                      ),
                      itemCount: entries.length,
                      itemBuilder: (_, idx) {
                        final e = entries[idx];
                        final isSelected = currentName.isNotEmpty &&
                            e.beanName.toLowerCase() == currentName;
                        final notes = e.tastingNotes
                            .split(',')
                            .map((s) => s.trim())
                            .where((s) => s.isNotEmpty)
                            .take(2)
                            .toList();
                        return RepaintBoundary(
                          child: Material(
                            color: AppTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  Navigator.of(context).pop(e.toSnapshotMap()),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.accentGold
                                        : AppTheme.borderWarm,
                                    width: isSelected ? 2.0 : 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryBrown
                                          .withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryBrown
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const CoffeeBeanIcon(
                                            size: 13,
                                            color: AppTheme.primaryBrown,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            e.roasteryName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppTheme.primaryBrown,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    SizedBox(
                                      height: 35,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          e.beanName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppTheme.textDark,
                                            fontSize: 12.5,
                                            height: 1.25,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${e.origin} · ${e.roastLevel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 4,
                                      runSpacing: 4,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF6EFEA),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            e.process,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppTheme.primaryBrown,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (notes.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFECFDF5),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              notes.join(' · '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF047857),
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const Spacer(),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 29,
                                      child: ElevatedButton.icon(
                                        onPressed: () => Navigator.of(context)
                                            .pop(e.toSnapshotMap()),
                                        icon: Icon(
                                          isSelected
                                              ? Icons.check_circle_rounded
                                              : CupertinoIcons.add_circled_solid,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        label: Text(
                                          isSelected ? 'Terpilih' : 'Pilih Biji',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: isSelected
                                              ? const Color(0xFF16A34A)
                                              : AppTheme.primaryBrown,
                                          padding: EdgeInsets.zero,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(9),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildManualTab() {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            children: [
              _manualField(_nameCtrl, 'Nama Biji Kopi (cth. Halu Cau Banana)'),
              const SizedBox(height: 10),
              _manualField(_roasteryCtrl, 'Nama Roastery (cth. Kopi Anjis)'),
              const SizedBox(height: 10),
              _manualField(
                _originProcessCtrl,
                'Origin & Proses (cth. Gunung Halu • Wine)',
              ),
              const SizedBox(height: 10),
              _manualField(
                _notesCtrl,
                'Tasting Notes (cth. Banana, Red Grape, Dark Cocoa)',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final name = _nameCtrl.text.trim().isEmpty
                        ? 'Specialty House Beans'
                        : _nameCtrl.text.trim();
                    final parts = _originProcessCtrl.text
                        .split(RegExp(r'[•,/]'))
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    Navigator.of(context).pop({
                      'name': name,
                      'roastery': _roasteryCtrl.text.trim().isEmpty
                          ? 'Guest Roastery'
                          : _roasteryCtrl.text.trim(),
                      'origin': parts.isNotEmpty ? parts.first : 'Indonesia',
                      'process': parts.length > 1 ? parts[1] : 'Specialty Process',
                      'roast_level': 'Light-Medium',
                      'tasting_notes': _notesCtrl.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList(),
                      'source': 'MANUAL_INPUT',
                    });
                  },
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: const Text(
                    'Gunakan Biji Kopi Ini',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _manualField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
        filled: true,
        fillColor: AppTheme.bgCream,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppTheme.borderWarm),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppTheme.primaryBrown, width: 1.4),
        ),
      ),
    );
  }
}
