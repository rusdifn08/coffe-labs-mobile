import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import '../models/business_stock_models.dart';
import '../services/business_stock_service.dart';

class BusinessStockOpnameScreen extends StatefulWidget {
  const BusinessStockOpnameScreen({super.key});

  @override
  State<BusinessStockOpnameScreen> createState() =>
      _BusinessStockOpnameScreenState();
}

class _BusinessStockOpnameScreenState extends State<BusinessStockOpnameScreen> {
  List<StockItem> _items = [];
  List<String> _customCategories = [];
  bool _isLoading = true;
  StockCategory? _selectedCategory;
  String? _selectedCustomCategory;
  int _gridColumns = 3;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStock();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStock() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      BusinessStockService.loadStockItems(),
      BusinessStockService.loadCustomCategories(),
      BusinessStockService.loadGridColumns(),
    ]);
    if (mounted) {
      setState(() {
        _items = results[0] as List<StockItem>;
        _customCategories = results[1] as List<String>;
        _gridColumns = results[2] as int;
        _isLoading = false;
      });
    }
  }

  List<StockItem> get _filteredItems {
    return _items.where((item) {
      if (_selectedCustomCategory != null) {
        if (item.displayCategoryLabel.toLowerCase() !=
            _selectedCustomCategory!.toLowerCase()) {
          return false;
        }
      } else if (_selectedCategory != null &&
          (item.customCategoryName?.isNotEmpty == true ||
              item.category != _selectedCategory)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchName = item.name.toLowerCase().contains(query);
        final matchSupplier = item.supplier.toLowerCase().contains(query);
        final matchNotes = item.notes.toLowerCase().contains(query);
        final matchCat = item.displayCategoryLabel.toLowerCase().contains(query);
        return matchName || matchSupplier || matchNotes || matchCat;
      }
      return true;
    }).toList();
  }

  Future<void> _showStockSettingsDialog() async {
    final customCatCtrl = TextEditingController();
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pengaturan stok',
      barrierColor: Colors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: StatefulBuilder(
          builder: (context, setModalState) => AlertDialog(
            key: const Key('stock_settings_dialog'),
            backgroundColor: BusinessTheme.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: BusinessTheme.borderSubtle),
            ),
            title: const Row(
              children: [
                Icon(Icons.tune_rounded, color: BusinessTheme.espressoPrimary, size: 22),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pengaturan Stok & Kategori Bahan',
                    style: TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Tata Letak Kartu Daftar Bahan (Desktop/Tablet)',
                    style: TextStyle(
                      color: BusinessTheme.espressoPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [1, 2, 3, 4].map((c) {
                      final active = _gridColumns == c;
                      return ChoiceChip(
                        label: Text(
                          '$c Kolom',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : BusinessTheme.textSecondary,
                          ),
                        ),
                        selected: active,
                        selectedColor: BusinessTheme.espressoPrimary,
                        backgroundColor: BusinessTheme.bgDark,
                        onSelected: (_) async {
                          await BusinessStockService.saveGridColumns(c);
                          if (mounted) setState(() => _gridColumns = c);
                          setModalState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Buat Kategori Custom Bahan Baku',
                    style: TextStyle(
                      color: BusinessTheme.espressoPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('stock_custom_category_input'),
                          controller: customCatCtrl,
                          decoration: InputDecoration(
                            hintText: 'Contoh: Matcha & Bubuk, Topping',
                            hintStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                            filled: true,
                            fillColor: BusinessTheme.bgDark,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(11),
                              borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        key: const Key('stock_add_custom_cat_btn'),
                        onPressed: () async {
                          final v = customCatCtrl.text.trim();
                          if (v.length < 2) return;
                          await BusinessStockService.addCustomCategory(v);
                          customCatCtrl.clear();
                          await _loadStock();
                          setModalState(() {});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BusinessTheme.espressoPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        child: const Text('Tambah'),
                      ),
                    ],
                  ),
                  if (_customCategories.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _customCategories.map((cat) {
                        return Chip(
                          label: Text(
                            cat,
                            style: const TextStyle(
                              color: BusinessTheme.espressoPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: BusinessTheme.bgDark,
                          deleteIcon: const Icon(CupertinoIcons.xmark_circle_fill, size: 16),
                          onDeleted: () async {
                            final verified =
                                await BusinessSecurityService.guardScope(
                              ctx,
                              scope: SecurityScope.deleteData,
                              actionLabel: 'Hapus Kategori Stok "$cat"',
                            );
                            if (!verified) return;
                            await BusinessStockService.removeCustomCategory(cat);
                            if (_selectedCustomCategory == cat) {
                              _selectedCustomCategory = null;
                            }
                            await _loadStock();
                            setModalState(() {});
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BusinessTheme.espressoPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      ),
    );
    customCatCtrl.dispose();
  }

  void _showAddStockItemDialog({StockItem? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final qtyCtrl = TextEditingController(
      text: editing != null
          ? (editing.currentQty == editing.currentQty.roundToDouble()
              ? editing.currentQty.toInt().toString()
              : editing.currentQty.toString())
          : '',
    );
    final minQtyCtrl = TextEditingController(
      text: editing != null ? editing.minQty.toInt().toString() : '200',
    );
    final costCtrl = TextEditingController(
      text: editing != null ? editing.costPerUnit.toString() : '0',
    );
    final supplierCtrl = TextEditingController(
      text: editing?.supplier ?? '',
    );
    final usageCtrl = TextEditingController(
      text: editing != null
          ? (editing.usagePerServing == editing.usagePerServing.roundToDouble()
              ? editing.usagePerServing.toInt().toString()
              : editing.usagePerServing.toString())
          : '15',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final newCustomCatCtrl = TextEditingController();

    StockCategory selectedCategory = editing?.category ?? StockCategory.beans;
    String? selectedCustomCat = editing?.customCategoryName;
    String selectedUnit = editing?.unit ?? 'g';
    bool creatingCustomCat = false;

    const unitChoices = ['g', 'ml', 'pcs', 'kg', 'L', 'botol', 'pack'];
    final nf = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup dialog bahan baku',
      barrierColor: Colors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: StatefulBuilder(
          builder: (context, setModalState) {
            final qtyVal = double.tryParse(qtyCtrl.text.trim()) ?? 0;
            final usageVal = double.tryParse(usageCtrl.text.trim()) ?? 15;
            final costVal = int.tryParse(costCtrl.text.trim()) ?? 0;
            final estCups = usageVal > 0 ? (qtyVal / usageVal).floor() : 0;
            final estAsset = (qtyVal * costVal).round();

            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  key: const Key('stock_add_edit_dialog'),
                  width: MediaQuery.of(context).size.width > 600
                      ? 560
                      : double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.88,
                  ),
                  decoration: BoxDecoration(
                    color: BusinessTheme.cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: BusinessTheme.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF231710).withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header Cerah
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
                        decoration: const BoxDecoration(
                          color: BusinessTheme.bgDark,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          border: Border(
                            bottom: BorderSide(color: BusinessTheme.borderSubtle),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: BusinessTheme.espressoPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                editing != null
                                    ? CupertinoIcons.pencil_circle_fill
                                    : CupertinoIcons.cube_box_fill,
                                color: BusinessTheme.espressoPrimary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    editing != null
                                        ? 'Edit Bahan Baku'
                                        : 'Tambah Bahan Baku Baru',
                                    style: const TextStyle(
                                      color: BusinessTheme.textLight,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const Text(
                                    'Lengkapi nama, kategori, stok, dan takaran sajian per cup',
                                    style: TextStyle(
                                      color: BusinessTheme.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(
                                CupertinoIcons.xmark_circle_fill,
                                color: BusinessTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Body Scrollable Terstruktur
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '1. Identitas & Kategori Bahan',
                                style: TextStyle(
                                  color: BusinessTheme.espressoPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                key: const Key('stock_name_input'),
                                controller: nameCtrl,
                                onChanged: (_) => setModalState(() {}),
                                decoration: _stockInputDeco(
                                  label: 'Nama Bahan Baku *',
                                  hint: 'Contoh: House Blend Arabica 1kg / Fresh Milk',
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Pilih Kategori Bahan:',
                                      style: TextStyle(
                                        color: BusinessTheme.textSecondary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setModalState(
                                      () => creatingCustomCat = !creatingCustomCat,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.add_circle_outline_rounded, size: 14, color: BusinessTheme.espressoPrimary),
                                          SizedBox(width: 4),
                                          Text(
                                            'Kategori Custom',
                                            style: TextStyle(
                                              color: BusinessTheme.espressoPrimary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (creatingCustomCat) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: newCustomCatCtrl,
                                        decoration: _stockInputDeco(
                                          label: 'Nama Kategori Baru',
                                          hint: 'Contoh: Matcha & Powder',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () async {
                                        final v = newCustomCatCtrl.text.trim();
                                        if (v.length < 2) return;
                                        await BusinessStockService.addCustomCategory(v);
                                        newCustomCatCtrl.clear();
                                        await _loadStock();
                                        setModalState(() {
                                          selectedCustomCat = v;
                                          selectedCategory = StockCategory.other;
                                          creatingCustomCat = false;
                                        });
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: BusinessTheme.espressoPrimary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                      ),
                                      child: const Text('Pakai'),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  ...StockCategory.values.map((c) {
                                    final active =
                                        selectedCustomCat == null && selectedCategory == c;
                                    return ChoiceChip(
                                      avatar: Icon(
                                        c.icon,
                                        size: 13.5,
                                        color: active ? Colors.white : BusinessTheme.espressoPrimary,
                                      ),
                                      label: Text(
                                        c.label,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: active ? Colors.white : BusinessTheme.textSecondary,
                                        ),
                                      ),
                                      selected: active,
                                      selectedColor: BusinessTheme.espressoPrimary,
                                      backgroundColor: BusinessTheme.bgDark,
                                      onSelected: (_) => setModalState(() {
                                        selectedCategory = c;
                                        selectedCustomCat = null;
                                      }),
                                    );
                                  }),
                                  ..._customCategories.map((cat) {
                                    final active = selectedCustomCat?.toLowerCase() ==
                                        cat.toLowerCase();
                                    return ChoiceChip(
                                      avatar: Icon(
                                        Icons.label_rounded,
                                        size: 13.5,
                                        color: active ? Colors.white : BusinessTheme.goldAccent,
                                      ),
                                      label: Text(
                                        cat,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: active ? Colors.white : BusinessTheme.textSecondary,
                                        ),
                                      ),
                                      selected: active,
                                      selectedColor: BusinessTheme.espressoPrimary,
                                      backgroundColor: BusinessTheme.bgDark,
                                      onSelected: (_) => setModalState(() {
                                        selectedCustomCat = cat;
                                        selectedCategory = StockCategory.other;
                                      }),
                                    );
                                  }),
                                ],
                              ),

                              const SizedBox(height: 16),
                              const Text(
                                '2. Satuan & Jumlah Stok',
                                style: TextStyle(
                                  color: BusinessTheme.espressoPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: unitChoices.map((u) {
                                  final active = selectedUnit == u;
                                  return ChoiceChip(
                                    label: Text(
                                      u,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: active ? Colors.white : BusinessTheme.textSecondary,
                                      ),
                                    ),
                                    selected: active,
                                    selectedColor: BusinessTheme.espressoPrimary,
                                    backgroundColor: BusinessTheme.bgDark,
                                    onSelected: (_) =>
                                        setModalState(() => selectedUnit = u),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      key: const Key('stock_qty_input'),
                                      controller: qtyCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      onChanged: (_) => setModalState(() {}),
                                      decoration: _stockInputDeco(
                                        label: 'Jumlah Stok ($selectedUnit) *',
                                        hint: '1000',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: minQtyCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      onChanged: (_) => setModalState(() {}),
                                      decoration: _stockInputDeco(
                                        label: 'Batas Alert Min ($selectedUnit)',
                                        hint: '200',
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),
                              const Text(
                                '3. Takaran Sajian, HPP & Supplier',
                                style: TextStyle(
                                  color: BusinessTheme.espressoPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: usageCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      onChanged: (_) => setModalState(() {}),
                                      decoration: _stockInputDeco(
                                        label: 'Pakai / Cup ($selectedUnit)',
                                        hint: '15',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: costCtrl,
                                      keyboardType: TextInputType.number,
                                      onChanged: (_) => setModalState(() {}),
                                      decoration: _stockInputDeco(
                                        label: 'Harga / $selectedUnit (Rp)',
                                        hint: '0',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: supplierCtrl,
                                      decoration: _stockInputDeco(
                                        label: 'Supplier',
                                        hint: 'Roastery / Grosir',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: notesCtrl,
                                      decoration: _stockInputDeco(
                                        label: 'Catatan (Opsional)',
                                        hint: 'Rak Chiller / Gudang',
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),
                              // Pratinjau Kapasitas & Nilai Aset
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: BusinessTheme.espressoPrimary.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: BusinessTheme.espressoPrimary.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.sparkles,
                                      color: BusinessTheme.espressoPrimary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Estimasi sajian: ~$estCups cup • Total nilai aset: ${nf.format(estAsset)}',
                                        style: const TextStyle(
                                          color: BusinessTheme.espressoPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Footer Actions
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: BusinessTheme.borderSubtle)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Batal'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BusinessTheme.espressoPrimary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () async {
                                final name = nameCtrl.text.trim();
                                final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                                if (name.isEmpty) return;
                                final built = StockItem(
                                  id: editing?.id ??
                                      'stock_${DateTime.now().microsecondsSinceEpoch}',
                                  name: name,
                                  category: selectedCategory,
                                  customCategoryName: selectedCustomCat,
                                  currentQty: qty,
                                  minQty: double.tryParse(minQtyCtrl.text.trim()) ?? 200,
                                  unit: selectedUnit,
                                  costPerUnit: int.tryParse(costCtrl.text.trim()) ?? 0,
                                  supplier: supplierCtrl.text.trim().isEmpty
                                      ? 'Mandiri'
                                      : supplierCtrl.text.trim(),
                                  usagePerServing:
                                      double.tryParse(usageCtrl.text.trim()) ?? 15,
                                  lastUpdated: DateTime.now(),
                                  notes: notesCtrl.text.trim(),
                                );
                                if (editing != null) {
                                  await BusinessStockService.updateItem(built);
                                } else {
                                  await BusinessStockService.addStockItem(built);
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                                await _loadStock();
                              },
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: Text(
                                editing != null ? 'Perbarui Bahan' : 'Simpan Bahan Baku',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _stockInputDeco({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: BusinessTheme.textSecondary, fontSize: 12.5),
      hintStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
      filled: true,
      fillColor: BusinessTheme.bgDark,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BusinessTheme.espressoPrimary, width: 1.4),
      ),
    );
  }

  void _showRestockDialog(StockItem item) {
    final qtyController = TextEditingController();
    final noteController = TextEditingController(text: 'Restock bahan operasional');
    final baristaController = TextEditingController(text: 'Barista Utama');

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Restock Bahan',
      barrierColor: Colors.black.withValues(alpha: 0.24),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AlertDialog(
          backgroundColor: BusinessTheme.cardBg,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: BusinessTheme.borderSubtle),
          ),
          title: Row(
            children: [
              const Icon(CupertinoIcons.plus_circle_fill, color: BusinessTheme.espressoPrimary, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Restock: ${item.name}',
                  style: const TextStyle(color: BusinessTheme.textLight, fontSize: 15, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stok saat ini: ${item.formattedQty} (Min: ${item.minQty.toInt()} ${item.unit})',
                style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: qtyController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  labelText: 'Jumlah Tambahan (${item.unit})',
                  labelStyle: const TextStyle(color: BusinessTheme.espressoPrimary, fontSize: 13),
                  hintText: 'Contoh: 1000',
                  hintStyle: const TextStyle(color: BusinessTheme.textMutedDark),
                  filled: true,
                  fillColor: BusinessTheme.bgDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                style: const TextStyle(color: BusinessTheme.textLight, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Catatan Pengiriman / Supplier',
                  labelStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                  filled: true,
                  fillColor: BusinessTheme.bgDark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: BusinessTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                final qty = double.tryParse(qtyController.text) ?? 0.0;
                if (qty > 0) {
                  Navigator.pop(ctx);
                  await BusinessStockService.restockItem(
                    itemId: item.id,
                    addQty: qty,
                    barista: baristaController.text,
                    note: noteController.text,
                  );
                  _loadStock();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Simpan Restock', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showUsageDialog(StockItem item) {
    final qtyController = TextEditingController();
    final noteController = TextEditingController();
    final baristaController = TextEditingController(text: 'Barista Utama');
    bool isWaste = false;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Pemakaian Stok',
      barrierColor: Colors.black.withValues(alpha: 0.24),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: BusinessTheme.cardBg,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: BusinessTheme.borderSubtle),
            ),
            title: Row(
              children: [
                Icon(
                  isWaste ? CupertinoIcons.trash_fill : CupertinoIcons.minus_circle_fill,
                  color: isWaste ? BusinessTheme.statusDanger : BusinessTheme.amberWarm,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isWaste ? 'Catat Waste: ${item.name}' : 'Pemakaian: ${item.name}',
                    style: const TextStyle(color: BusinessTheme.textLight, fontSize: 15, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stok saat ini: ${item.formattedQty}',
                  style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Pemakaian Bar'),
                      selected: !isWaste,
                      onSelected: (val) => setDialogState(() => isWaste = !val),
                      selectedColor: BusinessTheme.amberWarm.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: !isWaste ? BusinessTheme.amberWarm : BusinessTheme.textMuted,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Waste / Rusak / Tumpah'),
                      selected: isWaste,
                      onSelected: (val) => setDialogState(() => isWaste = val),
                      selectedColor: BusinessTheme.statusDanger.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: isWaste ? BusinessTheme.statusDanger : BusinessTheme.textMuted,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'Jumlah (${item.unit})',
                    labelStyle: TextStyle(
                      color: isWaste ? BusinessTheme.statusDanger : BusinessTheme.amberWarm,
                      fontSize: 13,
                    ),
                    hintText: 'Contoh: 250',
                    hintStyle: const TextStyle(color: BusinessTheme.textMutedDark),
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  style: const TextStyle(color: BusinessTheme.textLight, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Alasan / Catatan Barista',
                    hintText: isWaste ? 'Susu overheat / biji dial-in' : 'Pemakaian batch seduh',
                    labelStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: BusinessTheme.textMuted)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final qty = double.tryParse(qtyController.text) ?? 0.0;
                  if (qty > 0) {
                    Navigator.pop(ctx);
                    await BusinessStockService.recordUsage(
                      itemId: item.id,
                      deductQty: qty,
                      barista: baristaController.text,
                      note: noteController.text,
                      isWaste: isWaste,
                    );
                    _loadStock();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isWaste ? BusinessTheme.statusDanger : BusinessTheme.amberWarm,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(isWaste ? 'Catat Waste' : 'Simpan Pemakaian',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogsModal() async {
    final logs = await BusinessStockService.loadRecentLogs();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (_, scrollCtrl) => Container(
          decoration: const BoxDecoration(
            color: BusinessTheme.modalBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BusinessTheme.borderHighlighted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(CupertinoIcons.clock_fill, color: BusinessTheme.goldAccent, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Riwayat Mutasi & Opname Stok',
                    style: TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: logs.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada catatan mutasi stok.',
                          style: TextStyle(color: BusinessTheme.textMuted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        itemCount: logs.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: BusinessTheme.borderSubtle),
                        itemBuilder: (ctx, idx) {
                          final log = logs[idx];
                          final isAdd = log.isAddition;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: (isAdd
                                            ? BusinessTheme.statusSuccess
                                            : BusinessTheme.amberWarm)
                                        .withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isAdd
                                        ? CupertinoIcons.arrow_down_left
                                        : CupertinoIcons.arrow_up_right,
                                    size: 16,
                                    color: isAdd
                                        ? BusinessTheme.statusSuccess
                                        : BusinessTheme.amberWarm,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        log.itemName,
                                        style: const TextStyle(
                                          color: BusinessTheme.textLight,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${log.actionType} • ${log.barista} • ${DateFormat('dd/MM HH:mm').format(log.timestamp)}',
                                        style: const TextStyle(
                                          color: BusinessTheme.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                      if (log.note.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          log.note,
                                          style: const TextStyle(
                                            color: BusinessTheme.textSecondary,
                                            fontSize: 11,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Text(
                                  log.formattedDelta,
                                  style: TextStyle(
                                    color: isAdd
                                        ? BusinessTheme.statusSuccess
                                        : BusinessTheme.amberWarm,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lowStockCount = BusinessStockService.getLowStockAlertCount(_items);
    final capacity = BusinessStockService.calculateTotalBrewCapacity(_items);

    final assetValuation = _items.fold<int>(
      0,
      (sum, it) => sum + (it.currentQty * it.costPerUnit).round(),
    );
    final nf = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          children: [
            Icon(CupertinoIcons.archivebox_fill, color: BusinessTheme.goldAccent, size: 20),
            SizedBox(width: 8),
            Text(
              'Stock Opname Bahan Baku',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('stock_settings_btn'),
            tooltip: 'Pengaturan Grid & Kategori Bahan',
            icon: const Icon(Icons.tune_rounded, color: BusinessTheme.espressoPrimary),
            onPressed: _showStockSettingsDialog,
          ),
          IconButton(
            tooltip: 'Tambah Bahan Baku',
            icon: const Icon(
              CupertinoIcons.plus_circle_fill,
              color: BusinessTheme.espressoPrimary,
            ),
            onPressed: _showAddStockItemDialog,
          ),
          IconButton(
            tooltip: 'Salin Daftar Restock Supplier',
            icon: const Icon(Icons.share_rounded, color: BusinessTheme.goldAccent),
            onPressed: () async {
              final alerts = _items
                  .where((i) => i.status != StockStatus.safe)
                  .map((i) => '- ${i.name}: sisa ${i.formattedQty} (Min ${i.minQty.toInt()} ${i.unit})')
                  .toList();
              final text = [
                '*LAPORAN STOK BAHAN KEDAI*',
                'Total Nilai Aset Stok: ${nf.format(assetValuation)}',
                alerts.isEmpty ? 'Semua stok dalam kondisi aman.' : 'Perlu Restock:\n${alerts.join('\n')}',
              ].join('\n');
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: text));
              if (mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Ringkasan stok & restock disalin ke clipboard!'),
                    backgroundColor: BusinessTheme.statusSuccess,
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.time, color: BusinessTheme.goldAccent),
            tooltip: 'Riwayat Log Opname',
            onPressed: _showLogsModal,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BusinessTheme.goldAccent),
            )
          : RefreshIndicator(
              color: BusinessTheme.goldAccent,
              backgroundColor: BusinessTheme.cardBg,
              onRefresh: _loadStock,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. KPI Top Summary Card
                          _buildSummaryRow(_items.length, lowStockCount, capacity, assetValuation),
                          const SizedBox(height: 16),

                          // 2. Search Box
                          _buildSearchBar(),
                          const SizedBox(height: 12),

                          // 3. Category Filter Chips
                          _buildCategoryFilters(),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'DAFTAR BAHAN BAKU (${_filteredItems.length})',
                                style: const TextStyle(
                                  color: BusinessTheme.goldAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                _selectedCustomCategory != null
                                    ? _selectedCustomCategory!
                                    : (_selectedCategory == null
                                        ? 'Semua Kategori'
                                        : _selectedCategory!.label),
                                style: const TextStyle(
                                  color: BusinessTheme.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 4. Stock Items Sliver List
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    sliver: _filteredItems.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.cube_box,
                                      size: 40,
                                      color: BusinessTheme.textMuted.withValues(alpha: 0.65),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _items.isEmpty
                                          ? 'Belum ada data bahan baku'
                                          : 'Tidak ada bahan baku yang cocok.',
                                      style: const TextStyle(
                                        color: BusinessTheme.textLight,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _items.isEmpty
                                          ? 'Tambahkan biji kopi, susu, sirup, atau kemasan kedai Anda untuk mulai menghitung estimasi cup.'
                                          : 'Ubah kata kunci pencarian atau filter kategori.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: BusinessTheme.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (_items.isEmpty) ...[
                                      const SizedBox(height: 14),
                                      ElevatedButton.icon(
                                        onPressed: _showAddStockItemDialog,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: BusinessTheme.espressoPrimary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        icon: const Icon(CupertinoIcons.plus, size: 16),
                                        label: const Text('Tambah Bahan Baku'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          )
                        : SliverLayoutBuilder(
                            builder: (context, sliverConstraints) {
                              final w = sliverConstraints.crossAxisExtent;
                              final cols = w >= 980
                                  ? _gridColumns
                                  : (w >= 620 ? 2 : 1);
                              return SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisExtent: 232,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (ctx, idx) =>
                                      _buildStockCard(_filteredItems[idx]),
                                  childCount: _filteredItems.length,
                                ),
                              );
                            },
                          ),
                  ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: 40),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryRow(int totalItems, int lowCount, int capacity, int assetValuation) {
    final valCompact = assetValuation >= 1000000
        ? 'Rp ${(assetValuation / 1000000).toStringAsFixed(1)}jt'
        : 'Rp ${(assetValuation / 1000).round()}k';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BusinessTheme.cardDecoration(hasGoldGlow: true),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem(
                label: 'Total Bahan',
                value: '$totalItems Item',
                color: BusinessTheme.textLight,
              ),
              Container(width: 1, height: 32, color: BusinessTheme.borderSubtle),
              _buildSummaryItem(
                label: 'Stok Menipis',
                value: '$lowCount Item',
                color: lowCount > 0 ? BusinessTheme.statusWarning : BusinessTheme.statusSuccess,
              ),
              Container(width: 1, height: 32, color: BusinessTheme.borderSubtle),
              _buildSummaryItem(
                label: 'Kapasitas Seduh',
                value: '~$capacity Cup',
                color: BusinessTheme.goldAccent,
              ),
            ],
          ),
          const Divider(height: 18, color: BusinessTheme.borderSubtle),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 15, color: BusinessTheme.statusSuccess),
              const SizedBox(width: 6),
              Text(
                'Estimasi Nilai Aset Stok Aktif: $valCompact',
                style: const TextStyle(
                  color: BusinessTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: BusinessTheme.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: BusinessTheme.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BusinessTheme.borderSubtle),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: BusinessTheme.textLight, fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Cari nama bahan, biji kopi, susu, sirup...',
          hintStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 13),
          prefixIcon: const Icon(CupertinoIcons.search, color: BusinessTheme.goldAccent, size: 18),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(CupertinoIcons.clear_circled_solid, color: BusinessTheme.textMuted, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onChanged: (val) => setState(() => _searchQuery = val),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: const Text('Semua'),
              selected:
                  _selectedCategory == null && _selectedCustomCategory == null,
              onSelected: (_) => setState(() {
                _selectedCategory = null;
                _selectedCustomCategory = null;
              }),
              selectedColor: BusinessTheme.espressoPrimary,
              labelStyle: TextStyle(
                color: (_selectedCategory == null &&
                        _selectedCustomCategory == null)
                    ? Colors.white
                    : BusinessTheme.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 11.5,
              ),
              backgroundColor: BusinessTheme.cardBg,
            ),
          ),
          ...StockCategory.values.map((cat) {
            final isSelected =
                _selectedCustomCategory == null && _selectedCategory == cat;
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ChoiceChip(
                avatar: Icon(
                  cat.icon,
                  size: 14,
                  color: isSelected ? Colors.white : BusinessTheme.goldAccent,
                ),
                label: Text(cat.label),
                selected: isSelected,
                onSelected: (_) => setState(() {
                  _selectedCategory = cat;
                  _selectedCustomCategory = null;
                }),
                selectedColor: BusinessTheme.espressoPrimary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : BusinessTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                ),
                backgroundColor: BusinessTheme.cardBg,
              ),
            );
          }),
          ..._customCategories.map((cat) {
            final isSelected = _selectedCustomCategory == cat;
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ChoiceChip(
                avatar: Icon(
                  Icons.label_rounded,
                  size: 14,
                  color: isSelected ? Colors.white : BusinessTheme.espressoPrimary,
                ),
                label: Text(cat),
                selected: isSelected,
                onSelected: (_) => setState(() {
                  _selectedCustomCategory = cat;
                  _selectedCategory = null;
                }),
                selectedColor: BusinessTheme.espressoPrimary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : BusinessTheme.textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.5,
                ),
                backgroundColor: BusinessTheme.cardBg,
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.only(right: 4.0),
            child: ActionChip(
              avatar: const Icon(
                Icons.add_rounded,
                size: 14,
                color: BusinessTheme.espressoPrimary,
              ),
              label: const Text(
                'Kategori',
                style: TextStyle(
                  color: BusinessTheme.espressoPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              backgroundColor: BusinessTheme.cardBg,
              onPressed: _showStockSettingsDialog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockCard(StockItem item) {
    final status = item.status;
    final isAlert = status == StockStatus.low || status == StockStatus.outOfStock;
    final nf = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Container(
      key: Key('stock_card_${item.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BusinessTheme.cardDecoration(
        borderRadius: 18,
        borderColor: isAlert
            ? status.color.withValues(alpha: 0.5)
            : BusinessTheme.borderSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Category Icon, Category Label Badge, Status Badge, Edit button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: BusinessTheme.espressoPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  item.customCategoryName?.isNotEmpty == true
                      ? Icons.label_rounded
                      : item.category.icon,
                  color: BusinessTheme.espressoPrimary,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.displayCategoryLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.espressoPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textLight,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: status.color.withValues(alpha: 0.5), width: 0.8),
                ),
                child: Text(
                  status.label,
                  style: TextStyle(
                    color: status.color,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => _showAddStockItemDialog(editing: item),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    CupertinoIcons.pencil,
                    size: 15,
                    color: BusinessTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Primary Qty & Capacity Row
          Row(
            children: [
              Expanded(
                child: Text(
                  item.formattedQty,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: BusinessTheme.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '~${item.estimatedServingsRemaining} cup',
                  style: const TextStyle(
                    color: BusinessTheme.espressoPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: item.stockPercentage,
              minHeight: 6,
              backgroundColor: BusinessTheme.bgSurface,
              valueColor: AlwaysStoppedAnimation<Color>(status.color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${item.supplier} • Min ${item.minQty.toInt()} ${item.unit} • Aset ${nf.format(item.totalAssetValueRp)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BusinessTheme.textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showRestockDialog(item),
                  icon: const Icon(CupertinoIcons.plus_circle, size: 13.5),
                  label: const Text('+ Stok', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BusinessTheme.espressoPrimary,
                    side: const BorderSide(color: BusinessTheme.espressoPrimary, width: 1.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showUsageDialog(item),
                  icon: const Icon(CupertinoIcons.minus_circle, size: 13.5),
                  label: const Text('Pakai', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BusinessTheme.textSecondary,
                    side: const BorderSide(color: BusinessTheme.borderHighlighted, width: 1.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
