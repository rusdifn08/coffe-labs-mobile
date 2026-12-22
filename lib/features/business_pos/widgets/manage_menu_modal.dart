import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../models/business_pos_models.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import 'add_menu_item_modal.dart';
import 'business_menu_asset_image.dart';

class ManageMenuModal extends StatefulWidget {
  final List<BusinessMenuItem> menuItems;
  final VoidCallback onMenuChanged;

  const ManageMenuModal({
    super.key,
    required this.menuItems,
    required this.onMenuChanged,
  });

  static void show(
    BuildContext context, {
    required List<BusinessMenuItem> menuItems,
    required VoidCallback onMenuChanged,
  }) {
    final isWide = MediaQuery.of(context).size.width > 650;
    if (isWide) {
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Tutup kelola katalog',
        barrierColor: Colors.black.withValues(alpha: 0.22),
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, _, _) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680, maxHeight: 800),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: ManageMenuModal(menuItems: menuItems, onMenuChanged: onMenuChanged),
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        barrierColor: Colors.black.withValues(alpha: 0.22),
        backgroundColor: Colors.transparent,
        builder: (ctx) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: ManageMenuModal(
            menuItems: menuItems,
            onMenuChanged: onMenuChanged,
          ),
        ),
      );
    }
  }

  @override
  State<ManageMenuModal> createState() => _ManageMenuModalState();
}

class _ManageMenuModalState extends State<ManageMenuModal> {
  late List<BusinessMenuItem> _items;
  String _activeTab = 'all'; // 'all', 'aod_only', 'pos_only'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.menuItems);
  }

  Future<void> _toggleAodDisplay(BusinessMenuItem item) async {
    final updated = item.copyWith(showInAod: !item.showInAod);
    setState(() {
      final index = _items.indexWhere((i) => i.id == item.id);
      if (index != -1) {
        _items[index] = updated;
      }
    });

    // Simpan perubahan ke backend & local cache
    await BusinessPosApiService.updateMenuItem(item.id, {
      'show_in_aod': updated.showInAod,
    });
    widget.onMenuChanged();
  }

  Future<void> _togglePosDisplay(BusinessMenuItem item) async {
    final updated = item.copyWith(showInPos: !item.showInPos);
    setState(() {
      final index = _items.indexWhere((i) => i.id == item.id);
      if (index != -1) {
        _items[index] = updated;
      }
    });

    // Simpan perubahan ke backend & local cache
    await BusinessPosApiService.updateMenuItem(item.id, {
      'show_in_pos': updated.showInPos,
    });
    widget.onMenuChanged();
  }

  Future<void> _deleteItem(BusinessMenuItem item) async {
    final confirm = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Konfirmasi hapus menu',
      barrierColor: Colors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: AlertDialog(
          backgroundColor: BusinessTheme.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(CupertinoIcons.trash_fill, color: BusinessTheme.statusDanger, size: 22),
              SizedBox(width: 8),
              Text(
                'Hapus Menu',
                style: TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Text(
            'Hapus "${item.name}" dari Menu Display dan Kasir?',
            style: const TextStyle(color: BusinessTheme.textSecondary, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal', style: TextStyle(color: BusinessTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.statusDanger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Hapus Menu'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true && mounted) {
      final verified = await BusinessSecurityService.guardScope(
        context,
        scope: SecurityScope.deleteData,
        actionLabel: 'Hapus Menu "${item.name}"',
      );
      if (!verified || !mounted) return;
      await BusinessPosApiService.deleteMenuItem(item.id, itemSnapshot: item);
      setState(() {
        _items.removeWhere((i) => i.id == item.id);
      });
      widget.onMenuChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((i) {
      if (_searchQuery.isNotEmpty && !i.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      if (_activeTab == 'aod_only') return i.showInAod;
      if (_activeTab == 'pos_only') return !i.showInAod && i.showInPos;
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: BusinessTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BusinessTheme.borderSubtle, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF231710).withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
            decoration: const BoxDecoration(
              color: BusinessTheme.bgDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(bottom: BorderSide(color: BusinessTheme.borderSubtle)),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.square_grid_2x2_fill,
                  color: BusinessTheme.espressoPrimary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kelola Katalog & Display AOD',
                        style: TextStyle(
                          color: BusinessTheme.textLight,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Pisahkan menu transaksi kasir dengan menu pajangan meja bar',
                        style: const TextStyle(
                          color: BusinessTheme.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    AddMenuItemModal.show(context, onMenuAdded: widget.onMenuChanged);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BusinessTheme.espressoPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(CupertinoIcons.plus, size: 14),
                  label: const Text('Tambah', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark_circle_fill, color: BusinessTheme.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Search Box & Segmented Tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                // Search Field
                TextFormField(
                  style: const TextStyle(color: BusinessTheme.textLight, fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(CupertinoIcons.search, color: BusinessTheme.textMuted, size: 18),
                    hintText: 'Cari menu kopi, minuman, atau pastry...',
                    hintStyle: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),

                const SizedBox(height: 10),

                // Tabs: All vs AOD vs Kasir Saja
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTabChip('all', 'Semua (${_items.length})'),
                      const SizedBox(width: 8),
                      _buildTabChip('aod_only', 'Pajangan AOD (${_items.where((i) => i.showInAod).length})'),
                      const SizedBox(width: 8),
                      _buildTabChip('pos_only', 'Kasir Saja (${_items.where((i) => !i.showInAod).length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // List of Items
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Tidak ada menu pada kategori ini.', style: TextStyle(color: BusinessTheme.textMuted)),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final item = filtered[i];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BusinessTheme.bgDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: item.showInAod
                                ? BusinessTheme.espressoPrimary.withValues(alpha: 0.25)
                                : BusinessTheme.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Thumbnail
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 50,
                                height: 50,
                                color: BusinessTheme.cardBg,
                                child: BusinessMenuAssetImage(
                                  assetUrl: item.assetUrl,
                                  assetFormat: item.assetFormat,
                                  fit: (item.hasVerifiedTransparency || item.assetUrl.startsWith('data:image/'))
                                      ? BoxFit.contain
                                      : BoxFit.cover,
                                  fallbackIconSize: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Detail Info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: BusinessTheme.textLight,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Text(
                                        item.formattedPrice,
                                        style: const TextStyle(
                                          color: BusinessTheme.espressoPrimary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '• ${item.category}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Single-Row Icon Toggles: Kasir ON/OFF | AOD ON/OFF
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _CompactVisibilityPill(
                                  icon: CupertinoIcons.bag_fill,
                                  label: 'Kasir',
                                  active: item.showInPos,
                                  activeColor: BusinessTheme.statusSuccess,
                                  onTap: () => _togglePosDisplay(item),
                                ),
                                const SizedBox(width: 5),
                                _CompactVisibilityPill(
                                  icon: CupertinoIcons.tv_fill,
                                  label: 'AOD',
                                  active: item.showInAod,
                                  activeColor: BusinessTheme.espressoPrimary,
                                  onTap: () => _toggleAodDisplay(item),
                                ),
                              ],
                            ),

                            const SizedBox(width: 4),

                            // Delete Action
                            IconButton(
                              icon: const Icon(CupertinoIcons.trash, color: BusinessTheme.statusDanger, size: 18),
                              onPressed: () => _deleteItem(item),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabChip(String key, String label) {
    final isSel = _activeTab == key;
    return InkWell(
      onTap: () => setState(() => _activeTab = key),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSel ? BusinessTheme.espressoPrimary : BusinessTheme.bgDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSel ? BusinessTheme.espressoPrimary : BusinessTheme.borderSubtle),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSel ? Colors.white : BusinessTheme.textSecondary,
            fontSize: 11.5,
            fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CompactVisibilityPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _CompactVisibilityPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = active ? activeColor : BusinessTheme.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: active ? c.withValues(alpha: 0.12) : BusinessTheme.cardBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: active ? c.withValues(alpha: 0.45) : BusinessTheme.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: c),
            const SizedBox(width: 4),
            Text(
              '$label ${active ? 'ON' : 'OFF'}',
              style: TextStyle(
                color: c,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
