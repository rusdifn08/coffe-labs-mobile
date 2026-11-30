import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';
import '../widgets/quick_price_stock_sheet.dart';
import 'seller_product_editor_screen.dart';

class SellerProductsListScreen extends ConsumerStatefulWidget {
  const SellerProductsListScreen({super.key});

  @override
  ConsumerState<SellerProductsListScreen> createState() =>
      _SellerProductsListScreenState();
}

class _SellerProductsListScreenState
    extends ConsumerState<SellerProductsListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  List<SellerProductModel> _filterBy(
    List<SellerProductModel> all,
    String status,
  ) {
    final q = _search.trim().toLowerCase();
    return all.where((p) {
      if (p.lifecycleStatus != status) return false;
      if (q.isEmpty) return true;
      return p.title.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerStoreControllerProvider);
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);

    final activeList = _filterBy(state.products, 'ACTIVE');
    final outList = _filterBy(state.products, 'OUT_OF_STOCK');
    final archList = _filterBy(state.products, 'ARCHIVED');
    final draftList = _filterBy(state.products, 'DRAFT');

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Produk Saya',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: const Color(0xFFC2410C),
          indicatorColor: const Color(0xFFC2410C),
          tabs: [
            Tab(text: 'Aktif (${activeList.length})'),
            Tab(text: 'Habis (${outList.length})'),
            Tab(text: 'Diarsipkan (${archList.length})'),
            Tab(text: 'Draf (${draftList.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Cari produk toko...',
                prefixIcon: const Icon(Icons.search, size: 19),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFECE2D6)),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildTabList(activeList, ctrl),
                _buildTabList(outList, ctrl),
                _buildTabList(archList, ctrl),
                _buildTabList(draftList, ctrl),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('seller_add_product_fab'),
        backgroundColor: const Color(0xFFC2410C),
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SellerProductEditorScreen(),
          ),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Produk'),
      ),
    );
  }

  Widget _buildTabList(
    List<SellerProductModel> items,
    SellerStoreNotifier ctrl,
  ) {
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada produk pada tab ini.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final p = items[idx];
        final priceText = p.minPriceIdr != p.maxPriceIdr
            ? '${CurrencyFormatter.formatRp(p.minPriceIdr)} - ${CurrencyFormatter.formatRp(p.maxPriceIdr)}'
            : CurrencyFormatter.formatRp(p.priceIdr);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: AppTheme.bgCream,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: OptimizedCoffeeImage(
                      imageUrlOrAsset: p.primaryImageUrl,
                      width: 62,
                      height: 62,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          priceText,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFC2410C),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Stok: ${p.stockQty} • Terjual: ${p.soldCount}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: Key('seller_quick_edit_${p.id}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBrown,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => QuickPriceStockSheet.show(
                      context,
                      product: p,
                      onApply: (price, stock, variants) =>
                          ctrl.quickUpdatePriceStock(
                        p,
                        priceIdr: price,
                        stockQty: stock,
                        variants: variants,
                      ),
                    ),
                    icon: const Icon(Icons.flash_on_rounded, size: 15),
                    label: const Text(
                      'Ubah Harga/Stok',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SellerProductEditorScreen(existingProduct: p),
                      ),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 15),
                    label: const Text(
                      'Ubah Detail',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'archive') ctrl.toggleArchiveProduct(p);
                      if (action == 'duplicate') ctrl.duplicateProduct(p);
                      if (action == 'delete') ctrl.deleteProduct(p.id);
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'archive',
                        child: Text(
                          p.lifecycleStatus == 'ARCHIVED'
                              ? 'Tampilkan Kembali'
                              : 'Arsipkan Produk',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'duplicate',
                        child: Text('Duplikat Produk'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Hapus Permanen',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
