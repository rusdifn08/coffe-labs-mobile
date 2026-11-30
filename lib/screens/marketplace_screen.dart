import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../features/bean_scanner/widgets/smart_bean_camera_popup_modal.dart';
import '../features/marketplace/widgets/marketplace_bottom_nav_bar.dart';
import '../features/marketplace/widgets/marketplace_cart_tab.dart';
import '../features/marketplace/widgets/marketplace_filter_sheet.dart';
import '../features/marketplace/widgets/marketplace_official_roastery_rail.dart';
import '../features/marketplace/widgets/marketplace_orders_tab.dart';
import '../features/marketplace/widgets/marketplace_roastery_tab.dart';
import '../features/marketplace/widgets/marketplace_wishlist_tab.dart';
import '../features/marketplace/widgets/shopee_coffee_product_card.dart';
import '../features/marketplace/widgets/shopee_quick_category_row.dart';
import '../features/marketplace/widgets/shopee_sort_filter_bar.dart';
import '../features/marketplace/widgets/shopee_sticky_search_header.dart';
import '../features/seller_store/domain/seller_store_models.dart';
import '../features/seller_store/presentation/screens/public_seller_storefront_screen.dart';
import '../models/marketplace_model.dart';
import '../services/marketplace_service.dart';
import '../theme/app_theme.dart';

/// Specialty Coffee Marketplace bergaya Shopee / Tokopedia terhubung penuh dengan Seller Center.
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final MarketplaceService _marketplaceService = MarketplaceService.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  int _activeTab = 0;
  String _selectedCategory = 'All';
  String _selectedRoast = 'All';
  String _selectedProcess = 'All';
  String _selectedSort = 'relevant';
  String _searchQuery = '';
  String? _selectedStoreId;
  String? _selectedStoreName;

  @override
  void initState() {
    super.initState();
    _marketplaceService.addListener(_onServiceUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _marketplaceService.refreshFromServer();
    });
  }

  @override
  void dispose() {
    _marketplaceService.removeListener(_onServiceUpdate);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  List<MarketplaceProduct> _getFilteredProducts() {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _marketplaceService.products.where((p) {
      if (_selectedStoreId != null && p.roasteryId != _selectedStoreId) {
        return false;
      }
      if (query.isNotEmpty) {
        final match = p.name.toLowerCase().contains(query) ||
            p.roasteryName.toLowerCase().contains(query) ||
            p.origin.toLowerCase().contains(query) ||
            p.roasteryCity.toLowerCase().contains(query) ||
            p.tastingNotes.any((n) => n.toLowerCase().contains(query));
        if (!match) return false;
      }
      if (_selectedCategory != 'All') {
        if (_selectedCategory == 'Natural') {
          if (!p.process.toLowerCase().contains('natural')) return false;
        } else if (_selectedCategory == 'Washed') {
          if (!p.process.toLowerCase().contains('washed')) return false;
        } else if (p.category != _selectedCategory) {
          return false;
        }
      }
      if (_selectedRoast != 'All' &&
          !p.roastProfile.toLowerCase().contains(_selectedRoast.toLowerCase())) {
        return false;
      }
      if (_selectedProcess != 'All' &&
          !p.process.toLowerCase().contains(_selectedProcess.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    switch (_selectedSort) {
      case 'latest':
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case 'bestseller':
        filtered.sort((a, b) => b.soldCount.compareTo(a.soldCount));
      case 'price_asc':
        filtered.sort((a, b) => a.price200g.compareTo(b.price200g));
      case 'price_desc':
        filtered.sort((a, b) => b.price200g.compareTo(a.price200g));
      default:
        filtered.sort((a, b) {
          final ratingCmp = b.rating.compareTo(a.rating);
          if (ratingCmp != 0) return ratingCmp;
          return b.soldCount.compareTo(a.soldCount);
        });
    }
    return filtered;
  }

  Future<void> _openFilterModal() async {
    final res = await MarketplaceFilterSheet.show(
      context,
      initialRoast: _selectedRoast,
      initialProcess: _selectedProcess,
    );
    if (res != null && mounted) {
      setState(() {
        _selectedRoast = res.roast;
        _selectedProcess = res.process;
      });
    }
  }

  void _selectStore(PublicSellerStoreSummary store) {
    setState(() {
      if (_selectedStoreId == store.id) {
        _selectedStoreId = null;
        _selectedStoreName = null;
      } else {
        _selectedStoreId = store.id;
        _selectedStoreName = store.storeName;
      }
    });
  }

  void _openStorefront(PublicSellerStoreSummary store) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicSellerStorefrontScreen(storeSlug: store.storeSlug),
      ),
    );
  }

  void _clearAllFilters() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'All';
      _selectedRoast = 'All';
      _selectedProcess = 'All';
      _selectedStoreId = null;
      _selectedStoreName = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = _marketplaceService.cartCount;
    final favCount = _marketplaceService.favoriteCount;
    final orderCount = _marketplaceService.orders.length;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      body: IndexedStack(
        index: _activeTab,
        children: [
          _buildHomeTab(cartCount),
          MarketplaceRoasteryTab(
            stores: _marketplaceService.publicStores,
            onOpenStore: _openStorefront,
          ),
          MarketplaceWishlistTab(
            marketplaceService: _marketplaceService,
            onExploreTap: () => setState(() => _activeTab = 0),
          ),
          MarketplaceCartTab(
            marketplaceService: _marketplaceService,
            onExploreTap: () => setState(() => _activeTab = 0),
          ),
          MarketplaceOrdersTab(
            marketplaceService: _marketplaceService,
            onExploreTap: () => setState(() => _activeTab = 0),
          ),
        ],
      ),
      bottomNavigationBar: MarketplaceBottomNavBar(
        currentIndex: _activeTab,
        favoriteCount: favCount,
        cartCount: cartCount,
        orderCount: orderCount,
        onTap: (idx) => setState(() => _activeTab = idx),
      ),
    );
  }

  Widget _buildHomeTab(int cartCount) {
    final filtered = _getFilteredProducts();
    final isTrulyEmpty = _marketplaceService.products.isEmpty &&
        _searchQuery.trim().isEmpty &&
        _selectedCategory == 'All' &&
        _selectedStoreId == null;

    return RefreshIndicator(
      onRefresh: _marketplaceService.refreshFromServer,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ShopeeStickySearchHeader(
            searchController: _searchCtrl,
            searchQuery: _searchQuery,
            cartCount: cartCount,
            onBack: () => Navigator.pop(context),
            onSearchChanged: (val) => setState(() => _searchQuery = val),
            onClearSearch: () {
              _searchCtrl.clear();
              setState(() => _searchQuery = '');
            },
            onCameraSearchTap: () => SmartBeanCameraPopupModal.show(context),
            onCartTap: () => setState(() => _activeTab = 3),
            onHistoryTap: () => setState(() => _activeTab = 4),
          ),
          SliverToBoxAdapter(
            child: ShopeeQuickCategoryRow(
              selectedCategory: _selectedCategory,
              onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
            ),
          ),
          SliverToBoxAdapter(
            child: MarketplaceOfficialRoasteryRail(
              stores: _marketplaceService.publicStores,
              selectedStoreId: _selectedStoreId,
              onStoreSelected: _selectStore,
              onSeeAllStores: () => setState(() => _activeTab = 1),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: ShopeeSortFilterHeaderDelegate(
              selectedSort: _selectedSort,
              selectedRoast: _selectedRoast,
              onSortSelected: (sort) => setState(() => _selectedSort = sort),
              onFilterTap: _openFilterModal,
            ),
          ),
          if (_selectedStoreName != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBrown.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppTheme.primaryBrown.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.storefront_rounded,
                          size: 15, color: AppTheme.primaryBrown),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Etalase: $_selectedStoreName (${filtered.length} produk)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryBrown,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _selectedStoreId = null;
                          _selectedStoreName = null;
                        }),
                        child: const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 17,
                          color: AppTheme.primaryBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_marketplaceService.isLoadingCatalog &&
              _marketplaceService.products.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                child: Column(
                  children: [
                    Icon(
                      isTrulyEmpty
                          ? Icons.storefront_outlined
                          : CupertinoIcons.search,
                      size: 46,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isTrulyEmpty
                          ? 'Marketplace Belum Memiliki Produk'
                          : 'Tidak ada produk kopi ditemukan',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isTrulyEmpty
                          ? 'Semua data dummy telah dihapus. Pemilik kafe atau roastery Business Plan dapat menambahkan produk resmi melalui Toolkit Business → Pengaturan Marketplace.'
                          : 'Ubah kata kunci pencarian atau reset filter kategori.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: isTrulyEmpty
                          ? _marketplaceService.refreshFromServer
                          : _clearAllFilters,
                      child: Text(
                        isTrulyEmpty ? 'Muat Ulang Katalog' : 'Tampilkan Semua Produk',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.52,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => ShopeeCoffeeProductCard(
                    product: filtered[index],
                  ),
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
