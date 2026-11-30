import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../controllers/system_control_sync_controller.dart';
import '../../models/admin_control_models.dart';

class AdminLiveBrewControlTabView extends ConsumerStatefulWidget {
  final LiveBrewAccessConfig config;
  final bool isMutating;

  const AdminLiveBrewControlTabView({
    super.key,
    required this.config,
    required this.isMutating,
  });

  @override
  ConsumerState<AdminLiveBrewControlTabView> createState() =>
      _AdminLiveBrewControlTabViewState();
}

class _AdminLiveBrewControlTabViewState
    extends ConsumerState<AdminLiveBrewControlTabView> {
  static const List<({String id, String title, String subtitle})> _tierOptions = [
    (id: 'free', title: 'Free / Semua', subtitle: 'Free, Pro & Bisnis'),
    (id: 'pro', title: 'Pro & Bisnis', subtitle: 'Minimal Coffee Labs Pro'),
    (id: 'business', title: 'Khusus Bisnis', subtitle: 'Khusus Kafe & Roastery'),
    (id: 'admin', title: 'Khusus Admin', subtitle: 'Mode internal QA Admin'),
  ];

  late bool _isEnabled;
  late String _broadcastMinTier;
  late String _studioMinTier;
  late bool _allowPublicViewer;
  late bool _allowWorldRecipe;
  late TextEditingController _maxFreeCtrl;
  late TextEditingController _maxProCtrl;
  late TextEditingController _maxBizCtrl;
  late TextEditingController _maxSessCtrl;
  late TextEditingController _upsellCtrl;

  @override
  void initState() {
    super.initState();
    _maxFreeCtrl = TextEditingController();
    _maxProCtrl = TextEditingController();
    _maxBizCtrl = TextEditingController();
    _maxSessCtrl = TextEditingController();
    _upsellCtrl = TextEditingController();
    _syncFromConfig(widget.config);
  }

  @override
  void didUpdateWidget(covariant AdminLiveBrewControlTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.broadcastMinTier != widget.config.broadcastMinTier ||
        oldWidget.config.tableQrStudioMinTier !=
            widget.config.tableQrStudioMinTier ||
        oldWidget.config.isLiveBrewEnabled != widget.config.isLiveBrewEnabled ||
        oldWidget.config.maxSeatsFree != widget.config.maxSeatsFree ||
        oldWidget.config.maxSeatsPro != widget.config.maxSeatsPro ||
        oldWidget.config.maxSeatsBusiness != widget.config.maxSeatsBusiness) {
      _syncFromConfig(widget.config);
    }
  }

  void _syncFromConfig(LiveBrewAccessConfig cfg) {
    _isEnabled = cfg.isLiveBrewEnabled;
    _broadcastMinTier = cfg.broadcastMinTier;
    _studioMinTier = cfg.tableQrStudioMinTier;
    _allowPublicViewer = cfg.allowPublicViewerWithoutLogin;
    _allowWorldRecipe = cfg.allowWorldRecipeLiveBrew;
    _maxFreeCtrl.text = '${cfg.maxSeatsFree}';
    _maxProCtrl.text = '${cfg.maxSeatsPro}';
    _maxBizCtrl.text = '${cfg.maxSeatsBusiness}';
    _maxSessCtrl.text = '${cfg.maxActiveSessionsPerUser}';
    _upsellCtrl.text = cfg.customUpsellMessage;
  }

  @override
  void dispose() {
    _maxFreeCtrl.dispose();
    _maxProCtrl.dispose();
    _maxBizCtrl.dispose();
    _maxSessCtrl.dispose();
    _upsellCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await ref.read(systemControlProvider.notifier).updateLiveBrewConfig(
          isLiveBrewEnabled: _isEnabled,
          broadcastMinTier: _broadcastMinTier,
          tableQrStudioMinTier: _studioMinTier,
          allowPublicViewerWithoutLogin: _allowPublicViewer,
          allowWorldRecipeLiveBrew: _allowWorldRecipe,
          maxSeatsFree: int.tryParse(_maxFreeCtrl.text.trim()) ?? 4,
          maxSeatsPro: int.tryParse(_maxProCtrl.text.trim()) ?? 15,
          maxSeatsBusiness: int.tryParse(_maxBizCtrl.text.trim()) ?? 100,
          maxActiveSessionsPerUser: int.tryParse(_maxSessCtrl.text.trim()) ?? 3,
          customUpsellMessage: _upsellCtrl.text.trim(),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? const Color(0xFF047857) : const Color(0xFFDC2626),
        content: Text(
          ok
              ? 'Aturan Live Brew disiarkan real-time ke semua pengguna!'
              : (ref.read(systemControlProvider).errorMessage ??
                  'Gagal menyimpan aturan Live Brew.'),
        ),
      ),
    );
  }

  Widget _buildTierGrid({
    required String selectedTier,
    required ValueChanged<String> onSelected,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        mainAxisExtent: 64,
      ),
      itemCount: _tierOptions.length,
      itemBuilder: (_, idx) {
        final opt = _tierOptions[idx];
        final active = selectedTier == opt.id;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelected(opt.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: active
                  ? AppTheme.primaryBrown.withValues(alpha: 0.08)
                  : AppTheme.bgCream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? AppTheme.primaryBrown : AppTheme.borderWarm,
                width: active ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        opt.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    Icon(
                      active
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 15,
                      color: active ? AppTheme.primaryBrown : AppTheme.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  opt.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _numBox(String label, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
        filled: true,
        fillColor: AppTheme.bgCream,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.borderWarm),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.borderWarm),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KONTROL AKSES LIVE BREW',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryBrown,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Hak Akses Free / Pro / Business & Kuota',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isEnabled,
                    activeThumbColor: const Color(0xFF047857),
                    onChanged: (v) => setState(() => _isEnabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                '1. Siaran Live Brew & World Recipe:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              _buildTierGrid(
                selectedTier: _broadcastMinTier,
                onSelected: (v) => setState(() => _broadcastMinTier = v),
              ),
              const SizedBox(height: 12),
              const Text(
                '2. Studio Meja, QR Meja & Pesanan KDS:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              _buildTierGrid(
                selectedTier: _studioMinTier,
                onSelected: (v) => setState(() => _studioMinTier = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _numBox('Meja Free', _maxFreeCtrl)),
                  const SizedBox(width: 8),
                  Expanded(child: _numBox('Meja Pro', _maxProCtrl)),
                  const SizedBox(width: 8),
                  Expanded(child: _numBox('Meja Bisnis', _maxBizCtrl)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: _numBox('Maks. Sesi', _maxSessCtrl),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _upsellCtrl,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
                      decoration: InputDecoration(
                        labelText: 'Pesan Kustom Saat Terkunci',
                        labelStyle: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textMuted,
                        ),
                        filled: true,
                        fillColor: AppTheme.bgCream,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderWarm),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.borderWarm),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Aktifkan di Timer World Recipe',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: _allowWorldRecipe,
                    onChanged: (v) => setState(() => _allowWorldRecipe = v),
                  ),
                ],
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Scan QR Pelanggan Tanpa Login',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: _allowPublicViewer,
                    onChanged: (v) => setState(() => _allowPublicViewer = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2A1E17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: widget.isMutating ? null : _save,
                  icon: const Icon(Icons.bolt_rounded, size: 17),
                  label: const Text(
                    'Simpan & Broadcast Live Brew Real-Time',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
