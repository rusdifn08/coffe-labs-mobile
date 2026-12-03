import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import 'business_enterprise_feature_card.dart';
import 'business_module_custom_icons.dart';
import 'business_navbar_customizer_sheet.dart';

Future<void> showBusinessHomeCardSettingsSheet(
  BuildContext context, {
  String? focusCardId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _BusinessHomeCardSettingsSheet(focusCardId: focusCardId),
  );
}

class _BusinessHomeCardSettingsSheet extends ConsumerStatefulWidget {
  final String? focusCardId;

  const _BusinessHomeCardSettingsSheet({this.focusCardId});

  @override
  ConsumerState<_BusinessHomeCardSettingsSheet> createState() =>
      _BusinessHomeCardSettingsSheetState();
}

class _BusinessHomeCardSettingsSheetState
    extends ConsumerState<_BusinessHomeCardSettingsSheet> {
  late final TextEditingController _targetCtrl;
  late final TextEditingController _taxCtrl;
  late final TextEditingController _serviceCtrl;
  late final TextEditingController _subtitleCtrl;

  @override
  void initState() {
    super.initState();
    final st = ref.read(businessEnterpriseProvider);
    _targetCtrl = TextEditingController(text: st.settings.dailyTargetRp.toString());
    _taxCtrl = TextEditingController(text: st.settings.taxPercent.toStringAsFixed(0));
    _serviceCtrl =
        TextEditingController(text: st.settings.serviceChargePercent.toStringAsFixed(0));

    final focusPref = widget.focusCardId == null
        ? null
        : st.cardPrefs.where((c) => c.id == widget.focusCardId).firstOrNull;
    _subtitleCtrl = TextEditingController(text: focusPref?.customSubtitle ?? '');
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _taxCtrl.dispose();
    _serviceCtrl.dispose();
    _subtitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveTargetsAndFocus() async {
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final cur = ref.read(businessEnterpriseProvider).settings;
    final target = int.tryParse(_targetCtrl.text.trim()) ?? cur.dailyTargetRp;
    final tax = double.tryParse(_taxCtrl.text.trim()) ?? cur.taxPercent;
    final svc = double.tryParse(_serviceCtrl.text.trim()) ?? cur.serviceChargePercent;

    await notifier.updateSettings(
      cur.copyWith(
        dailyTargetRp: target.clamp(100000, 500000000),
        taxPercent: tax.clamp(0, 25),
        serviceChargePercent: svc.clamp(0, 25),
      ),
    );
    if (widget.focusCardId != null) {
      await notifier.updateCardStyle(
        widget.focusCardId!,
        customSubtitle: _subtitleCtrl.text.trim(),
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan Dashboard & Kartu Bisnis disimpan!'),
          backgroundColor: BusinessTheme.statusSuccess,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessEnterpriseProvider);
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final cards = state.orderedAllCards;
    final focusMeta =
        widget.focusCardId != null ? BusinessModuleMeta.byId(widget.focusCardId!) : null;
    final focusPref = widget.focusCardId != null
        ? cards.where((c) => c.id == widget.focusCardId).firstOrNull
        : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: BusinessTheme.modalBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 +
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: BusinessTheme.borderHighlighted,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: BusinessTheme.goldAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengaturan Kartu & Dashboard Home',
                      style: TextStyle(
                        color: BusinessTheme.textLight,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Sesuaikan tata letak kartu, warna aksen & target harian',
                      style: TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => notifier.resetCardsToDefault(),
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (focusMeta != null && focusPref != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: BusinessTheme.bgDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: BusinessTheme.borderHighlighted),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kustomisasi Cepat: ${focusMeta.title}',
                            style: const TextStyle(
                              color: BusinessTheme.textLight,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Warna Aksen Kartu',
                            style: TextStyle(
                              color: BusinessTheme.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: List.generate(
                              BusinessTheme.featureAccentPalette.length,
                              (idx) {
                                final col = BusinessTheme.featureAccentPalette[idx];
                                final selected = focusPref.accentIndex == idx;
                                return GestureDetector(
                                  key: Key('cfg_color_dot_$idx'),
                                  onTap: () => notifier.updateCardStyle(
                                    focusMeta.id,
                                    accentIndex: idx,
                                  ),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color: col,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selected
                                            ? BusinessTheme.textLight
                                            : Colors.white,
                                        width: selected ? 2.5 : 1.5,
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(
                                            Icons.check,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _subtitleCtrl,
                            decoration: InputDecoration(
                              labelText: 'Catatan / Subjudul Kartu (Opsional)',
                              hintText: focusMeta.defaultSubtitle,
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // 1. Tata Letak, Gaya Kartu, Tema Ikon & Target Harian
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BusinessTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TAMPILAN HOME & GAYA VISUAL',
                          style: TextStyle(
                            color: BusinessTheme.goldAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Tata Letak Grid Desktop / Tablet',
                          style: TextStyle(
                            color: BusinessTheme.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            (BusinessGridPreset.compact5x2, '5×2 (1 Halaman)'),
                            (BusinessGridPreset.balanced4x3, '4×3 Seimbang'),
                            (BusinessGridPreset.spacious3x4, '3×4 Luas'),
                          ].map((item) {
                            final selected = state.settings.gridPreset == item.$1;
                            return ChoiceChip(
                              key: Key('cfg_grid_${item.$1.name}'),
                              label: Text(
                                item.$2,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : BusinessTheme.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              selected: selected,
                              selectedColor: BusinessTheme.espressoPrimary,
                              backgroundColor: Colors.white,
                              onSelected: (_) => notifier.updateSettings(
                                state.settings.copyWith(gridPreset: item.$1),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Gaya Kartu Modul',
                          style: TextStyle(
                            color: BusinessTheme.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            (BusinessCardStyle.minimalClean, 'Minimalis'),
                            (BusinessCardStyle.softTint, 'Soft Tint'),
                            (BusinessCardStyle.outlinedPro, 'Outlined Pro'),
                          ].map((item) {
                            final selected = state.settings.cardStyle == item.$1;
                            return ChoiceChip(
                              key: Key('cfg_card_style_${item.$1.name}'),
                              label: Text(
                                item.$2,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : BusinessTheme.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              selected: selected,
                              selectedColor: BusinessTheme.espressoPrimary,
                              backgroundColor: Colors.white,
                              onSelected: (_) => notifier.updateSettings(
                                state.settings.copyWith(cardStyle: item.$1),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Tema Ikon Kustom Senada',
                          style: TextStyle(
                            color: BusinessTheme.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            (BusinessIconStyle.duotoneWarm, 'Duotone Warm'),
                            (BusinessIconStyle.monoEspresso, 'Espresso Mono'),
                            (BusinessIconStyle.vibrantPro, 'Vibrant Pro'),
                          ].map((item) {
                            final selected = state.settings.iconStyle == item.$1;
                            return ChoiceChip(
                              key: Key('cfg_icon_style_${item.$1.name}'),
                              label: Text(
                                item.$2,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : BusinessTheme.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              selected: selected,
                              selectedColor: BusinessTheme.espressoPrimary,
                              backgroundColor: Colors.white,
                              onSelected: (_) => notifier.updateSettings(
                                state.settings.copyWith(iconStyle: item.$1),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                              SwitchListTile.adaptive(
                                key: const Key('cfg_toggle_kpi_strip'),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                activeTrackColor: BusinessTheme.goldAccent,
                                title: const Text(
                                  'Tampilkan Ringkasan KPI Omset di Home',
                                  style: TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                value: state.settings.showKpiStrip,
                                onChanged: (v) => notifier.updateSettings(
                                  state.settings.copyWith(showKpiStrip: v),
                                ),
                              ),
                              if (state.settings.showKpiStrip)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      FilterChip(
                                        key: const Key('cfg_kpi_omset'),
                                        label: const Text(
                                          'Omset Hari Ini',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        selected: state.settings.showKpiOmset,
                                        selectedColor: const Color(0xFFFFF3E0),
                                        checkmarkColor:
                                            BusinessTheme.espressoPrimary,
                                        onSelected: (v) => notifier.updateSettings(
                                          state.settings
                                              .copyWith(showKpiOmset: v),
                                        ),
                                      ),
                                      FilterChip(
                                        key: const Key('cfg_kpi_transaksi'),
                                        label: const Text(
                                          'Transaksi',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        selected:
                                            state.settings.showKpiTransaksi,
                                        selectedColor: const Color(0xFFFFF3E0),
                                        checkmarkColor:
                                            BusinessTheme.espressoPrimary,
                                        onSelected: (v) => notifier.updateSettings(
                                          state.settings
                                              .copyWith(showKpiTransaksi: v),
                                        ),
                                      ),
                                      FilterChip(
                                        key: const Key('cfg_kpi_cup'),
                                        label: const Text(
                                          'Cup Kopi',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        selected: state.settings.showKpiCup,
                                        selectedColor: const Color(0xFFFFF3E0),
                                        checkmarkColor:
                                            BusinessTheme.espressoPrimary,
                                        onSelected: (v) => notifier.updateSettings(
                                          state.settings.copyWith(showKpiCup: v),
                                        ),
                                      ),
                                      FilterChip(
                                        key: const Key('cfg_kpi_rata'),
                                        label: const Text(
                                          'Rata-rata',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        selected: state.settings.showKpiRataRata,
                                        selectedColor: const Color(0xFFFFF3E0),
                                        checkmarkColor:
                                            BusinessTheme.espressoPrimary,
                                        onSelected: (v) => notifier.updateSettings(
                                          state.settings
                                              .copyWith(showKpiRataRata: v),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              SwitchListTile.adaptive(
                                key: const Key('cfg_toggle_card_metric'),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                activeTrackColor: BusinessTheme.goldAccent,
                                title: const Text(
                                  'Tampilkan Metrik Live pada Kartu',
                                  style: TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                value: state.settings.showCardMetric,
                                onChanged: (v) => notifier.updateSettings(
                                  state.settings.copyWith(showCardMetric: v),
                                ),
                              ),
                              SwitchListTile.adaptive(
                                key: const Key('cfg_toggle_insights_home'),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                activeTrackColor: BusinessTheme.goldAccent,
                                title: const Text(
                                  'Tampilkan Jam Sibuk & Top Menu di Home',
                                  style: TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Default tersedia di menu Keuangan -> Analitik',
                                  style: TextStyle(
                                    color: BusinessTheme.textMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                                value: state.settings.showOperationalInsights,
                                onChanged: (v) => notifier.updateSettings(
                                  state.settings.copyWith(showOperationalInsights: v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _targetCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Target Omset / Hari (Rp)',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _taxCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Pajak %',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _serviceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Service %',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 1.5 Customisasi Tombol Navbar Bawah (Kiri, Tengah, Kanan)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BusinessTheme.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.space_dashboard_rounded,
                            color: BusinessTheme.goldAccent,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CUSTOMISASI NAVBAR BAWAH',
                                style: TextStyle(
                                  color: BusinessTheme.goldAccent,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${BusinessNavSlotOption.byTabIndex(state.settings.navSlotLeftIndex, fallbackIndex: 1).label} • '
                                '${BusinessNavSlotOption.byTabIndex(state.settings.navSlotCenterIndex, fallbackIndex: 2).label} • '
                                '${BusinessNavSlotOption.byTabIndex(state.settings.navSlotRightIndex, fallbackIndex: 3).label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: BusinessTheme.textLight,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          key: const Key('cfg_open_navbar_customizer_btn'),
                          onPressed: () =>
                              showBusinessNavbarCustomizerSheet(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: BusinessTheme.espressoPrimary,
                            side: const BorderSide(
                              color: BusinessTheme.borderHighlighted,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Atur Navbar',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Module Card Visibility, Pin & Order List
                  const Text(
                    'KELOLA KARTU MODUL BISNIS',
                    style: TextStyle(
                      color: BusinessTheme.goldAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...cards.map((pref) {
                    final meta = BusinessModuleMeta.byId(pref.id);
                    final accent = BusinessTheme.featureAccentPalette[
                        pref.accentIndex % BusinessTheme.featureAccentPalette.length];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: pref.isVisible ? BusinessTheme.bgDark : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: pref.isPinned
                              ? accent.withValues(alpha: 0.5)
                              : BusinessTheme.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: [
                          BusinessModuleCustomIcon(
                            moduleId: pref.id,
                            accentColor: accent,
                            style: state.settings.iconStyle,
                            size: 36,
                            badgeRadius: 10,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  meta.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: List.generate(
                                      BusinessTheme.featureAccentPalette.length,
                                      (idx) {
                                        final c = BusinessTheme.featureAccentPalette[idx];
                                        final active = pref.accentIndex == idx;
                                        return GestureDetector(
                                          onTap: () => notifier.updateCardStyle(
                                            pref.id,
                                            accentIndex: idx,
                                          ),
                                          child: Container(
                                            width: 13,
                                            height: 13,
                                            margin: const EdgeInsets.only(right: 5, top: 4),
                                            decoration: BoxDecoration(
                                              color: c,
                                              shape: BoxShape.circle,
                                              border: active
                                                  ? Border.all(
                                                      color: BusinessTheme.textLight,
                                                      width: 1.5,
                                                    )
                                                  : null,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: Key('cfg_pin_${pref.id}'),
                            tooltip: 'Sematkan di Atas',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                            icon: Icon(
                              pref.isPinned
                                  ? CupertinoIcons.pin_fill
                                  : CupertinoIcons.pin,
                              size: 16,
                              color: pref.isPinned ? accent : BusinessTheme.textMuted,
                            ),
                            onPressed: () => notifier.toggleCardPinned(pref.id),
                          ),
                          IconButton(
                            tooltip: 'Naikkan',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                            icon: const Icon(
                              Icons.arrow_upward_rounded,
                              size: 17,
                              color: BusinessTheme.textSecondary,
                            ),
                            onPressed: () => notifier.moveCard(pref.id, -1),
                          ),
                          IconButton(
                            tooltip: 'Turunkan',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                            icon: const Icon(
                              Icons.arrow_downward_rounded,
                              size: 17,
                              color: BusinessTheme.textSecondary,
                            ),
                            onPressed: () => notifier.moveCard(pref.id, 1),
                          ),
                          Switch.adaptive(
                            key: Key('cfg_vis_${pref.id}'),
                            activeTrackColor: accent,
                            value: pref.isVisible,
                            onChanged: (_) => notifier.toggleCardVisibility(pref.id),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const Key('cfg_save_cards_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saveTargetsAndFocus,
              child: const Text(
                'Simpan Pengaturan Dashboard',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
