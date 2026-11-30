import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';

class SellerVouchersShowcasesScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SellerVouchersShowcasesScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SellerVouchersShowcasesScreen> createState() =>
      _SellerVouchersShowcasesScreenState();
}

class _SellerVouchersShowcasesScreenState
    extends ConsumerState<SellerVouchersShowcasesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateVoucherDialog(SellerStoreNotifier ctrl) async {
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _CreateVoucherDialog(),
    );
    if (payload == null) return;
    await ctrl.createVoucher(payload);
  }

  Future<void> _openCreateShowcaseDialog(SellerStoreNotifier ctrl) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateShowcaseDialog(),
    );
    if (name == null || name.isEmpty) return;
    await ctrl.createShowcase(name);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerStoreControllerProvider);
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Promosi & Etalase Toko',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: const Color(0xFFC2410C),
          indicatorColor: const Color(0xFFC2410C),
          tabs: [
            Tab(
              key: const Key('seller_tab_vouchers'),
              text: 'Voucher Promo (${state.vouchers.length})',
            ),
            Tab(
              key: const Key('seller_tab_showcases'),
              text: 'Etalase Toko (${state.showcases.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _VouchersTab(
            vouchers: state.vouchers,
            onCreate: () => _openCreateVoucherDialog(ctrl),
            onToggle: ctrl.toggleVoucher,
          ),
          _ShowcasesTab(
            showcases: state.showcases,
            onCreate: () => _openCreateShowcaseDialog(ctrl),
            onDelete: ctrl.deleteShowcase,
          ),
        ],
      ),
    );
  }
}

class _CreateVoucherDialog extends StatefulWidget {
  const _CreateVoucherDialog();

  @override
  State<_CreateVoucherDialog> createState() => _CreateVoucherDialogState();
}

class _CreateVoucherDialogState extends State<_CreateVoucherDialog> {
  final _codeCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _valueCtrl = TextEditingController(text: '10000');
  final _minSpendCtrl = TextEditingController(text: '50000');
  final _quotaCtrl = TextEditingController(text: '50');
  String _kind = 'FIXED_IDR';

  @override
  void dispose() {
    _codeCtrl.dispose();
    _titleCtrl.dispose();
    _valueCtrl.dispose();
    _minSpendCtrl.dispose();
    _quotaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buat Voucher Toko'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('voucher_code_field'),
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode Voucher',
                hintText: 'Mis. KOPIHEMAT',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('voucher_title_field'),
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Promo',
                hintText: 'Mis. Diskon Roasting Awal Bulan',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jenis Diskon',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Potongan Nominal (Rp)'),
                  selected: _kind == 'FIXED_IDR',
                  onSelected: (_) => setState(() {
                    _kind = 'FIXED_IDR';
                    if (_valueCtrl.text.trim() == '10') {
                      _valueCtrl.text = '10000';
                    }
                  }),
                ),
                ChoiceChip(
                  label: const Text('Persentase (%)'),
                  selected: _kind == 'PERCENTAGE_BPS',
                  onSelected: (_) => setState(() {
                    _kind = 'PERCENTAGE_BPS';
                    if (_valueCtrl.text.trim() == '10000') {
                      _valueCtrl.text = '10';
                    }
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('voucher_value_field'),
              controller: _valueCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _kind == 'PERCENTAGE_BPS'
                    ? 'Persentase Diskon (%)'
                    : 'Nominal Potongan (Rp)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('voucher_min_spend_field'),
              controller: _minSpendCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimal Belanja (Rp)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('voucher_quota_field'),
              controller: _quotaCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kuota Pemakaian',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('voucher_submit_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC2410C),
          ),
          onPressed: () {
            final code = _codeCtrl.text.trim().toUpperCase();
            if (code.isEmpty) return;
            final rawVal = int.tryParse(_valueCtrl.text.trim()) ?? 10000;
            final finalVal = _kind == 'PERCENTAGE_BPS'
                ? (rawVal.clamp(1, 90) * 100)
                : rawVal.clamp(1000, 10000000);
            final minSpend = int.tryParse(_minSpendCtrl.text.trim()) ?? 0;
            final quota = (int.tryParse(_quotaCtrl.text.trim()) ?? 50)
                .clamp(1, 100000);
            final title = _titleCtrl.text.trim().isEmpty
                ? 'Promo $code'
                : _titleCtrl.text.trim();
            Navigator.of(context).pop({
              'voucher_code': code,
              'title': title,
              'discount_kind': _kind,
              'discount_value': finalVal,
              'min_spend_idr': minSpend,
              'usage_quota': quota,
              if (_kind == 'PERCENTAGE_BPS') 'max_discount_cap_idr': 50000,
            });
          },
          child: const Text('Aktifkan Voucher'),
        ),
      ],
    );
  }
}

class _CreateShowcaseDialog extends StatefulWidget {
  const _CreateShowcaseDialog();

  @override
  State<_CreateShowcaseDialog> createState() => _CreateShowcaseDialogState();
}

class _CreateShowcaseDialogState extends State<_CreateShowcaseDialog> {
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Etalase Toko'),
      content: TextField(
        key: const Key('showcase_name_field'),
        controller: _nameCtrl,
        decoration: const InputDecoration(
          labelText: 'Nama Etalase',
          hintText: 'Mis. Arabika Gayo, Paket Drip Bag',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('showcase_submit_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC2410C),
          ),
          onPressed: () {
            final text = _nameCtrl.text.trim();
            if (text.isEmpty) return;
            Navigator.of(context).pop(text);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _VouchersTab extends StatelessWidget {
  final List<SellerVoucherModel> vouchers;
  final VoidCallback onCreate;
  final Future<void> Function(String id) onToggle;

  const _VouchersTab({
    required this.vouchers,
    required this.onCreate,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('seller_create_voucher_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC2410C),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: onCreate,
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: const Text('Buat Voucher Baru'),
          ),
        ),
        const SizedBox(height: 14),
        if (vouchers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                'Belum ada voucher promo toko.\nBuat kode diskon untuk mendongkrak pesanan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, height: 1.45),
              ),
            ),
          )
        else
          ...vouchers.map(
            (v) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: v.isActive
                      ? const Color(0xFFFED7AA)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.local_offer_rounded,
                      color: Color(0xFFC2410C),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              v.voucherCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                                color: Color(0xFFC2410C),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                v.discountBadge,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF047857),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          v.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Min. ${CurrencyFormatter.formatRp(v.minSpendIdr)} • Kuota ${v.usedCount}/${v.usageQuota}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    key: Key('voucher_toggle_${v.id}'),
                    value: v.isActive,
                    onChanged: (_) => onToggle(v.id),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ShowcasesTab extends StatelessWidget {
  final List<SellerShowcaseModel> showcases;
  final VoidCallback onCreate;
  final Future<void> Function(String id) onDelete;

  const _ShowcasesTab({
    required this.showcases,
    required this.onCreate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('seller_create_showcase_btn'),
            onPressed: onCreate,
            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
            label: const Text('Tambah Etalase Toko'),
          ),
        ),
        const SizedBox(height: 14),
        if (showcases.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                'Belum ada etalase khusus.\nKelompokkan biji kopi agar pembeli mudah memilih.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, height: 1.45),
              ),
            ),
          )
        else
          ...showcases.map(
            (s) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFECE2D6)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.collections_bookmark_outlined,
                    color: AppTheme.primaryBrown,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${s.productsCount} produk terhubung',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus etalase',
                    onPressed: () => onDelete(s.id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFB91C1C),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
