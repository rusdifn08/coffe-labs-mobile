import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';

/// Dialog cerah berlatar blur untuk memilih kategori preset cafe/resto
/// sekaligus membuat kategori custom milik owner.
/// Hanya kategori yang aktif di sini yang muncul di dropdown Tambah Menu POS.
Future<void> showMenuCategoryManagerDialog(BuildContext context) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup pengelola kategori menu',
    barrierColor: Colors.black.withValues(alpha: 0.22),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, _) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: const _MenuCategoryManagerDialogBody(),
      );
    },
  );
}

class _MenuCategoryManagerDialogBody extends ConsumerStatefulWidget {
  const _MenuCategoryManagerDialogBody();

  @override
  ConsumerState<_MenuCategoryManagerDialogBody> createState() =>
      _MenuCategoryManagerDialogBodyState();
}

class _MenuCategoryManagerDialogBodyState
    extends ConsumerState<_MenuCategoryManagerDialogBody> {
  final TextEditingController _customCtrl = TextEditingController();

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCustom() async {
    final text = _customCtrl.text.trim();
    if (text.length < 2) return;
    await ref
        .read(businessEnterpriseProvider.notifier)
        .addCustomMenuCategory(text);
    _customCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final ent = ref.watch(businessEnterpriseProvider);
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final settings = ent.settings;
    final enabledLower =
        settings.enabledMenuCategories.map((e) => e.toLowerCase()).toSet();

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          key: const Key('menu_category_manager_dialog'),
          width: MediaQuery.of(context).size.width > 560 ? 520 : double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
          padding: const EdgeInsets.all(20),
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
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.82,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: BusinessTheme.espressoPrimary
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.category_rounded,
                          color: BusinessTheme.espressoPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kategori Menu Kedai & Resto',
                              style: TextStyle(
                                color: BusinessTheme.textLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Pilih kategori yang ditampilkan saat tambah menu & filter kasir.',
                              style: TextStyle(
                                color: BusinessTheme.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          color: BusinessTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Input kategori custom owner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: BusinessTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Buat Kategori Custom',
                          style: TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('custom_category_input'),
                                controller: _customCtrl,
                                onSubmitted: (_) => _submitCustom(),
                                style: const TextStyle(
                                  color: BusinessTheme.textLight,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      'Contoh: Rice Bowl, Mocktail, Signature Seasonal',
                                  hintStyle: const TextStyle(
                                    color: BusinessTheme.textMuted,
                                    fontSize: 12,
                                  ),
                                  filled: true,
                                  fillColor: BusinessTheme.cardBg,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(11),
                                    borderSide: const BorderSide(
                                      color: BusinessTheme.borderSubtle,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(11),
                                    borderSide: const BorderSide(
                                      color: BusinessTheme.borderSubtle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              key: const Key('add_custom_category_btn'),
                              onPressed: _submitCustom,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BusinessTheme.espressoPrimary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text(
                                'Tambah',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (settings.customMenuCategories.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Kategori Custom Anda',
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
                      children: settings.customMenuCategories.map((cat) {
                        return Chip(
                          label: Text(
                            cat,
                            style: const TextStyle(
                              color: BusinessTheme.espressoPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: BusinessTheme.espressoPrimary
                              .withValues(alpha: 0.08),
                          side: BorderSide(
                            color: BusinessTheme.espressoPrimary
                                .withValues(alpha: 0.35),
                          ),
                          deleteIcon: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 16,
                            color: BusinessTheme.espressoPrimary,
                          ),
                          onDeleted: () => notifier.removeCustomMenuCategory(cat),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Katalog Kategori Bawaan (Tap untuk Aktif/Nonaktif)',
                          style: TextStyle(
                            color: BusinessTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${settings.availableMenuCategories.length} Aktif',
                        style: const TextStyle(
                          color: BusinessTheme.statusSuccess,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BusinessEnterpriseSettings
                        .allBuiltInMenuCategories
                        .map((cat) {
                      final active = enabledLower.contains(cat.toLowerCase());
                      return FilterChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            color: active
                                ? Colors.white
                                : BusinessTheme.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        selected: active,
                        selectedColor: BusinessTheme.espressoPrimary,
                        backgroundColor: BusinessTheme.bgDark,
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: active
                              ? BusinessTheme.espressoPrimary
                              : BusinessTheme.borderSubtle,
                        ),
                        onSelected: (_) => notifier.toggleMenuCategory(cat),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BusinessTheme.espressoPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text(
                        'Selesai & Terapkan',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
