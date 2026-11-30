import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/seller_store_models.dart';

class QuickPriceStockSheet extends StatefulWidget {
  final SellerProductModel product;
  final Future<void> Function(
    int priceIdr,
    int stockQty,
    List<SellerVariantModel> variants,
  ) onApply;

  const QuickPriceStockSheet({
    super.key,
    required this.product,
    required this.onApply,
  });

  static Future<void> show(
    BuildContext context, {
    required SellerProductModel product,
    required Future<void> Function(
      int priceIdr,
      int stockQty,
      List<SellerVariantModel> variants,
    ) onApply,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => QuickPriceStockSheet(product: product, onApply: onApply),
    );
  }

  @override
  State<QuickPriceStockSheet> createState() => _QuickPriceStockSheetState();
}

class _QuickPriceStockSheetState extends State<QuickPriceStockSheet> {
  late TextEditingController _priceCtrl;
  late TextEditingController _stockCtrl;
  final List<TextEditingController> _varPriceCtrls = [];
  final List<TextEditingController> _varStockCtrls = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController(text: '${widget.product.priceIdr}');
    _stockCtrl = TextEditingController(text: '${widget.product.stockQty}');
    for (final v in widget.product.variants) {
      _varPriceCtrls.add(TextEditingController(text: '${v.priceIdr}'));
      _varStockCtrls.add(TextEditingController(text: '${v.stockQty}'));
    }
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    for (final c in _varPriceCtrls) {
      c.dispose();
    }
    for (final c in _varStockCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final hasVar = widget.product.hasVariants && widget.product.variants.isNotEmpty;
    if (!hasVar) {
      final p = int.tryParse(_priceCtrl.text.trim()) ?? widget.product.priceIdr;
      final s = int.tryParse(_stockCtrl.text.trim()) ?? widget.product.stockQty;
      await widget.onApply(p.clamp(100, 99999999), s.clamp(0, 999999), const []);
    } else {
      final updated = <SellerVariantModel>[];
      int minP = 999999999;
      int sumStock = 0;
      for (var i = 0; i < widget.product.variants.length; i++) {
        final v = widget.product.variants[i];
        final p = (int.tryParse(_varPriceCtrls[i].text.trim()) ?? v.priceIdr)
            .clamp(100, 99999999);
        final s = (int.tryParse(_varStockCtrls[i].text.trim()) ?? v.stockQty)
            .clamp(0, 999999);
        if (p < minP) minP = p;
        sumStock += s;
        updated.add(v.copyWith(priceIdr: p, stockQty: s));
      }
      await widget.onApply(minP, sumStock, updated);
    }
    if (!mounted) return;
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasVar = widget.product.hasVariants && widget.product.variants.isNotEmpty;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          16,
          18,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.flash_on_rounded, color: Color(0xFFC2410C)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ubah Harga & Stok • ${widget.product.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!hasVar) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('quick_price_input'),
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga (Rp)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('quick_stock_input'),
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
            ] else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.product.variants.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    final v = widget.product.variants[i];
                    return Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            v.variantLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _varPriceCtrls[i],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Harga',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _varStockCtrls[i],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stok',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('quick_save_price_stock_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryBrown,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan'),
            ),
          ],
        ),
      ),
    );
  }
}
