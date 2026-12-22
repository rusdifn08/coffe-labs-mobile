import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../models/business_pos_models.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import '../widgets/add_menu_item_modal.dart';
import '../widgets/business_menu_asset_image.dart';
import '../widgets/menu_category_manager_dialog.dart';
import '../widgets/menu_grid_configurator_modal.dart';

/// Halaman Manajemen Menu terdedikasi di Sidebar Business Mode.
/// Mengatur seluruh katalog menu yang tampil di Kasir (`showInPos`) dan
/// Display AOD Meja (`showInAod`), tambah/hapus menu, serta tata letak grid Kasir.
class BusinessMenuManagementScreen extends StatefulWidget {
  const BusinessMenuManagementScreen({super.key});

  @override
  State<BusinessMenuManagementScreen> createState() =>
      _BusinessMenuManagementScreenState();
}

class _BusinessMenuManagementScreenState
    extends State<BusinessMenuManagementScreen> {
  BusinessStoreConfig _config = BusinessStoreConfig.defaultBarConfig();
  List<BusinessMenuItem> _items = [];
  List<BusinessMenuItem> _trashItems = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filterMode = 'all'; // 'all', 'pos', 'aod', 'hidden', 'trash'

  @override
  void initState() {
    super.initState();
    BusinessPosApiService.menuChangeNotifier.addListener(_onExternalChange);
    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onExternalChange);
    _loadData();
  }

  @override
  void dispose() {
    BusinessPosApiService.menuChangeNotifier.removeListener(_onExternalChange);
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    _loadData(silent: true);
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent && mounted && _items.isEmpty) {
      setState(() => _isLoading = true);
    }
    final conf = await BusinessPosApiService.fetchStoreConfig();
    final items = await BusinessPosApiService.fetchMenuList();
    final trash = await BusinessPosApiService.loadTrashMenuItems();
    if (!mounted) return;
    setState(() {
      if (conf != null) _config = conf;
      _items = items;
      _trashItems = trash;
      _isLoading = false;
    });
  }

  Future<void> _togglePos(BusinessMenuItem item) async {
    final updated = item.copyWith(showInPos: !item.showInPos);
    setState(() {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx != -1) _items[idx] = updated;
    });
    await BusinessPosApiService.updateMenuItem(item.id, {
      'show_in_pos': updated.showInPos,
    });
  }

  Future<void> _toggleAod(BusinessMenuItem item) async {
    final updated = item.copyWith(showInAod: !item.showInAod);
    setState(() {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx != -1) _items[idx] = updated;
    });
    await BusinessPosApiService.updateMenuItem(item.id, {
      'show_in_aod': updated.showInAod,
    });
  }

  Future<void> _deleteItem(BusinessMenuItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Pindahkan ke Tempat Sampah?',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '"${item.name}" akan disembunyikan langsung dari Kasir & Display AOD dan disimpan di Tempat Sampah agar bisa dipulihkan kapan saja.',
          style: const TextStyle(color: BusinessTheme.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final verified = await BusinessSecurityService.guardScope(
      context,
      scope: SecurityScope.deleteData,
      actionLabel: 'Hapus Menu "${item.name}"',
    );
    if (!verified || !mounted) return;
    await BusinessPosApiService.deleteMenuItem(item.id, itemSnapshot: item);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${item.name}" dipindahkan ke Tempat Sampah.'),
        backgroundColor: BusinessTheme.espressoPrimary,
      ),
    );
  }

  Future<void> _restoreItem(BusinessMenuItem item) async {
    final restored = await BusinessPosApiService.restoreMenuItem(item.id);
    if (!mounted) return;
    if (restored != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${restored.name}" berhasil dipulihkan.'),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    }
  }

  Future<void> _permanentDeleteItem(BusinessMenuItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Permanen?',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Menu "${item.name}" akan dihapus permanen dari Tempat Sampah dan tidak dapat dipulihkan.',
          style: const TextStyle(color: BusinessTheme.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final verified = await BusinessSecurityService.guardScope(
      context,
      scope: SecurityScope.deleteData,
      actionLabel: 'Hapus Permanen "${item.name}"',
    );
    if (!verified || !mounted) return;
    await BusinessPosApiService.permanentDeleteMenuItem(item.id);
  }

  List<BusinessMenuItem> get _filteredItems {
    final q = _searchQuery.trim().toLowerCase();
    final source = _filterMode == 'trash' ? _trashItems : _items;
    return source.where((item) {
      if (q.isNotEmpty &&
          !item.name.toLowerCase().contains(q) &&
          !item.category.toLowerCase().contains(q)) {
        return false;
      }
      switch (_filterMode) {
        case 'pos':
          return item.showInPos;
        case 'aod':
          return item.showInAod;
        case 'hidden':
          return !item.showInPos && !item.showInAod;
        case 'trash':
          return true;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;
    final posCount = _items.where((e) => e.showInPos).length;
    final aodCount = _items.where((e) => e.showInAod).length;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              decoration: const BoxDecoration(
                color: BusinessTheme.cardBg,
                border: Border(
                  bottom: BorderSide(color: BusinessTheme.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      CupertinoIcons.square_list_fill,
                      color: BusinessTheme.goldAccent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengaturan Menu Kasir & Display',
                          style: TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Semua menu di Kasir & Pajangan AOD diatur dari sini',
                          style: TextStyle(
                            color: BusinessTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => MenuGridConfiguratorModal(
                          config: _config,
                          onConfigUpdated: _loadData,
                        ),
                      );
                    },
                    icon: const Icon(Icons.grid_view_rounded, size: 16),
                    label: const Text('Grid Kasir'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BusinessTheme.espressoPrimary,
                      side: const BorderSide(
                        color: BusinessTheme.borderHighlighted,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => showMenuCategoryManagerDialog(context),
                    icon: const Icon(Icons.category_rounded, size: 15),
                    label: const Text(
                      'Kategori',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BusinessTheme.espressoPrimary,
                      side: const BorderSide(
                        color: BusinessTheme.borderHighlighted,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () =>
                        AddMenuItemModal.show(context, onMenuAdded: _loadData),
                    icon: const Icon(CupertinoIcons.plus, size: 16),
                    label: const Text(
                      'Tambah Menu',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessTheme.espressoPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Muat Ulang',
                    onPressed: _loadData,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: BusinessTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // KPI Summary + Search + Filter Chips
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: const TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 13.5,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Cari nama menu atau kategori...',
                            hintStyle: const TextStyle(
                              color: BusinessTheme.textMutedDark,
                              fontSize: 12.5,
                            ),
                            prefixIcon: const Icon(
                              CupertinoIcons.search,
                              size: 18,
                              color: BusinessTheme.goldAccent,
                            ),
                            filled: true,
                            fillColor: BusinessTheme.cardBg,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: const BorderSide(
                                color: BusinessTheme.borderSubtle,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: const BorderSide(
                                color: BusinessTheme.goldAccent,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('all', 'Semua (${_items.length})'),
                        const SizedBox(width: 8),
                        _filterChip('pos', 'Tampil di Kasir ($posCount)'),
                        const SizedBox(width: 8),
                        _filterChip('aod', 'Display AOD ($aodCount)'),
                        const SizedBox(width: 8),
                        _filterChip(
                          'hidden',
                          'Nonaktif (${_items.where((e) => !e.showInPos && !e.showInAod).length})',
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          'trash',
                          'Tempat Sampah (${_trashItems.length})',
                          isTrash: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Responsive Grid of Menu Cards
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: BusinessTheme.goldAccent,
                      ),
                    )
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _filterMode == 'trash'
                                    ? CupertinoIcons.trash
                                    : CupertinoIcons.square_grid_2x2,
                                size: 42,
                                color: BusinessTheme.textMutedDark,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _filterMode == 'trash'
                                    ? 'Tempat sampah kosong.'
                                    : 'Belum ada menu pada filter ini.',
                                style: const TextStyle(
                                  color: BusinessTheme.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (_filterMode != 'trash') ...[
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () => AddMenuItemModal.show(
                                    context,
                                    onMenuAdded: _loadData,
                                  ),
                                  icon: const Icon(CupertinoIcons.plus, size: 16),
                                  label: const Text('Tambah Menu Pertama'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: BusinessTheme.espressoPrimary,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final w = constraints.maxWidth;
                            final cols = w >= 1040 ? 3 : (w >= 620 ? 2 : 1);
                            return RefreshIndicator(
                              onRefresh: _loadData,
                              child: GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  24,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 124,
                                ),
                                itemCount: filtered.length,
                                itemBuilder: (_, idx) {
                                  final item = filtered[idx];
                                  return _MenuSettingCard(
                                    item: item,
                                    isTrashView: _filterMode == 'trash',
                                    onTogglePos: () => _togglePos(item),
                                    onToggleAod: () => _toggleAod(item),
                                    onDelete: () => _deleteItem(item),
                                    onRestore: () => _restoreItem(item),
                                    onPermanentDelete: () =>
                                        _permanentDeleteItem(item),
                                  );
                                },
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label, {bool isTrash = false}) {
    final selected = _filterMode == id;
    final activeBg = isTrash
        ? BusinessTheme.statusDanger
        : BusinessTheme.espressoPrimary;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected
              ? Colors.white
              : (isTrash && _trashItems.isNotEmpty
                  ? BusinessTheme.statusDanger
                  : BusinessTheme.textSecondary),
        ),
      ),
      selected: selected,
      showCheckmark: false,
      backgroundColor: BusinessTheme.cardBg,
      selectedColor: activeBg,
      side: BorderSide(
        color: selected
            ? activeBg
            : (isTrash && _trashItems.isNotEmpty
                ? BusinessTheme.statusDanger.withValues(alpha: 0.45)
                : BusinessTheme.borderSubtle),
      ),
      onSelected: (_) => setState(() => _filterMode = id),
    );
  }
}

class _MenuSettingCard extends StatelessWidget {
  final BusinessMenuItem item;
  final bool isTrashView;
  final VoidCallback onTogglePos;
  final VoidCallback onToggleAod;
  final VoidCallback onDelete;
  final VoidCallback onRestore;
  final VoidCallback onPermanentDelete;

  const _MenuSettingCard({
    required this.item,
    this.isTrashView = false,
    required this.onTogglePos,
    required this.onToggleAod,
    required this.onDelete,
    required this.onRestore,
    required this.onPermanentDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BusinessTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTrashView
              ? BusinessTheme.statusDanger.withValues(alpha: 0.35)
              : (item.showInPos
                  ? BusinessTheme.goldAccent.withValues(alpha: 0.45)
                  : BusinessTheme.borderSubtle),
        ),
        boxShadow: [
          BoxShadow(
            color: BusinessTheme.espressoPrimary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 66,
              height: 66,
              color: BusinessTheme.bgDark,
              child: BusinessMenuAssetImage(
                assetUrl: item.assetUrl,
                assetFormat: item.assetFormat,
                fit: (item.hasVerifiedTransparency ||
                        item.assetUrl.startsWith('data:image/'))
                    ? BoxFit.contain
                    : BoxFit.cover,
                fallbackIconSize: 28,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.formattedPrice} • ${item.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (isTrashView)
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onRestore,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF15803D).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF15803D).withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.restore_rounded,
                                size: 13,
                                color: Color(0xFF15803D),
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Pulihkan Menu',
                                style: TextStyle(
                                  color: Color(0xFF15803D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      _MiniToggleChip(
                        icon: CupertinoIcons.bag_fill,
                        label: 'Kasir ${item.showInPos ? 'ON' : 'OFF'}',
                        active: item.showInPos,
                        activeColor: const Color(0xFF16A34A),
                        onTap: onTogglePos,
                      ),
                      const SizedBox(width: 6),
                      _MiniToggleChip(
                        icon: CupertinoIcons.tv_fill,
                        label: 'AOD ${item.showInAod ? 'ON' : 'OFF'}',
                        active: item.showInAod,
                        activeColor: BusinessTheme.espressoPrimary,
                        onTap: onToggleAod,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: isTrashView ? 'Hapus Permanen' : 'Hapus ke Tempat Sampah',
            onPressed: isTrashView ? onPermanentDelete : onDelete,
            icon: Icon(
              isTrashView
                  ? CupertinoIcons.delete_solid
                  : CupertinoIcons.trash,
              color: BusinessTheme.statusDanger,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniToggleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _MiniToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.14)
              : BusinessTheme.bgDark,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.55)
                : BusinessTheme.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 12,
              color: active ? activeColor : BusinessTheme.textMutedDark,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? activeColor : BusinessTheme.textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
