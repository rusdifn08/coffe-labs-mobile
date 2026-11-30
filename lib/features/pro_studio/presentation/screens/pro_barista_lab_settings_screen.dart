import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/pro_studio_models.dart';
import '../controllers/pro_studio_controller.dart';

class ProBaristaLabSettingsScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const ProBaristaLabSettingsScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<ProBaristaLabSettingsScreen> createState() =>
      _ProBaristaLabSettingsScreenState();
}

class _ProBaristaLabSettingsScreenState
    extends ConsumerState<ProBaristaLabSettingsScreen> {
  late ProBaristaLabSettings _draft = const ProBaristaLabSettings();
  final _grinderSearchCtrl = TextEditingController();
  final _customNameCtrl = TextEditingController();
  final _customMicronCtrl = TextEditingController(text: '25');
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(proStudioControllerProvider.notifier)
          .initialize(previewOnly: widget.previewOnly),
    );
  }

  @override
  void dispose() {
    _grinderSearchCtrl.dispose();
    _customNameCtrl.dispose();
    _customMicronCtrl.dispose();
    super.dispose();
  }

  void _syncOnce(ProStudioState state) {
    if (_hydrated) return;
    _draft = state.lab;
    _customNameCtrl.text = state.lab.customGrinderName ?? '';
    if (state.lab.customMicronsPerClick != null) {
      _customMicronCtrl.text =
          state.lab.customMicronsPerClick!.toStringAsFixed(1);
    }
    _hydrated = true;
  }

  Future<void> _testVoiceAssistant() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '🔊 Memutar tes suara Barista (${_draft.ttsLanguageMode}, ${_draft.ttsSpeechRate.toStringAsFixed(2)}x, jeda ${_draft.ttsPreAlertLeadSec} dtk)',
        ),
      ),
    );
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      final tts = FlutterTts();
      await tts.setLanguage(_draft.ttsLanguageMode == 'en-US' ? 'en-US' : 'id-ID');
      await tts.setSpeechRate(_draft.ttsSpeechRate);
      await tts.setPitch(_draft.ttsVoicePitch);
      await tts.speak(
        _draft.ttsLanguageMode == 'en-US'
            ? 'Ready for next pour in ${_draft.ttsPreAlertLeadSec} seconds.'
            : 'Siap tuang tahap berikutnya dalam ${_draft.ttsPreAlertLeadSec} detik.',
      );
    } catch (_) {}
  }

  Future<void> _save() async {
    await ref.read(proStudioControllerProvider.notifier).saveLabSettings(_draft);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ProStudioState>(proStudioControllerProvider, (prev, next) {
      if (next.lastNotice != null && next.lastNotice != prev?.lastNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.lastNotice!)),
        );
        ref.read(proStudioControllerProvider.notifier).clearNotice();
      }
    });

    final state = ref.watch(proStudioControllerProvider);
    _syncOnce(state);

    final query = _grinderSearchCtrl.text.trim().toLowerCase();
    final catalog = state.grinders.where((g) {
      if (query.isEmpty) return true;
      return g.fullName.toLowerCase().contains(query) ||
          g.burrType.toLowerCase().contains(query);
    }).toList();

    final activeGrinder = ProLabMath.resolveGrinder(_draft, state.grinders);
    final refTranslation = ProLabMath.translateMicrons(
      targetMicrons: 660,
      grinder: activeGrinder,
      userZeroOffset: _draft.userZeroClickOffset,
    );
    final darcyPreview = ProLabMath.scaleRecipeWithDarcy(
      origDoseG: 20.0,
      origWaterMl: 300.0,
      origTempC: 93,
      origGrindMicrons: 660,
      origDurationSec: 180,
      settings: _draft,
      grinder: activeGrinder,
    );

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pro Barista Lab Settings',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          _LabCard(
            title: '1. Personal Grinder Vault & Micron Translator',
            children: [
              Container(
                key: const Key('pro_lab_live_grind_pill'),
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF93C5FD)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SIMULASI TERJEMAHAN 660 µm (MEDIUM-FINE)',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '⚙️ ${refTranslation.formattedPill}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _grinderSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 18),
                  labelText: 'Cari Grinder Anda (C40, Timemore, 1Zpresso...)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final g in catalog)
                    ChoiceChip(
                      key: Key('grinder_chip_${g.grinderCode}'),
                      label: Text(
                        g.fullName,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: _draft.activeGrinderCode == g.grinderCode,
                      selectedColor: const Color(0xFFDBEAFE),
                      onSelected: (_) => setState(
                        () => _draft =
                            _draft.copyWith(activeGrinderCode: g.grinderCode),
                      ),
                    ),
                  ChoiceChip(
                    key: const Key('grinder_chip_CUSTOM'),
                    label: const Text('+ Custom µm/click'),
                    selected: _draft.activeGrinderCode == 'CUSTOM_GRINDER',
                    selectedColor: const Color(0xFFDBEAFE),
                    onSelected: (_) => setState(
                      () => _draft =
                          _draft.copyWith(activeGrinderCode: 'CUSTOM_GRINDER'),
                    ),
                  ),
                ],
              ),
              if (_draft.activeGrinderCode == 'CUSTOM_GRINDER') ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _customNameCtrl,
                        onChanged: (v) => setState(
                          () => _draft = _draft.copyWith(customGrinderName: v),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Nama Grinder Kustom',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _customMicronCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (v) => setState(
                          () => _draft = _draft.copyWith(
                            customMicronsPerClick: double.tryParse(v) ?? 25.0,
                          ),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'µm/Click',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Zero-Point Offset (Kompensasi Chirp Burr)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${_draft.userZeroClickOffset >= 0 ? '+' : ''}${_draft.userZeroClickOffset.toStringAsFixed(0)} klik',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ],
              ),
              Slider(
                min: -8,
                max: 8,
                divisions: 16,
                value: _draft.userZeroClickOffset.clamp(-8.0, 8.0),
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(userZeroClickOffset: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LabCard(
            title: '2. Physics-Based Smart Brew Scaler (Darcy Law)',
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Auto-Scale Semua World Recipes ke Dosis Favorit',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('pro_lab_autoscale_switch'),
                    value: _draft.autoScaleWorldRecipes,
                    onChanged: (v) => setState(
                      () => _draft = _draft.copyWith(autoScaleWorldRecipes: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Dosis Kopi Favorit Saya',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${_draft.preferredCoffeeDoseG.toStringAsFixed(0)} g',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ],
              ),
              Slider(
                key: const Key('pro_lab_dose_slider'),
                min: 8.0,
                max: 40.0,
                divisions: 32,
                value: _draft.preferredCoffeeDoseG.clamp(8.0, 40.0),
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(preferredCoffeeDoseG: v),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF3EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Contoh Resep 20g/300ml -> Otomatis disesuaikan menjadi ${darcyPreview.targetDoseG.toStringAsFixed(0)}g / ${darcyPreview.scaledWaterMl.toStringAsFixed(0)}ml • ${darcyPreview.scaledTempC}°C • ${darcyPreview.translatedGrind.formattedPill} (${darcyPreview.scaledDurationSec} dtk)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryBrown,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Flavor Bias Default & Preset Air',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const [
                  ('BALANCED', 'Balanced'),
                  ('EXTRA_SWEET', 'Extra Sweet'),
                  ('BRIGHT_CLARITY', 'Bright Acidity'),
                  ('HEAVY_BODY', 'Heavy Body'),
                ].map((b) {
                  return ChoiceChip(
                    label: Text(b.$2, style: const TextStyle(fontSize: 11.5)),
                    selected: _draft.flavorBiasMode == b.$1,
                    selectedColor: const Color(0xFFFFECB3),
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(flavorBiasMode: b.$1),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LabCard(
            title: '3. Asisten Suara Barista (TTS) & Brew Atmosphere',
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Aktifkan Pemandu Suara Selama Timer Seduh',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    value: _draft.ttsVoiceEnabled,
                    onChanged: (v) => setState(
                      () => _draft = _draft.copyWith(ttsVoiceEnabled: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Peringatan Sebelum Tuangan Berikutnya',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [3, 5, 7].map((sec) {
                  return ChoiceChip(
                    label: Text('$sec detik'),
                    selected: _draft.ttsPreAlertLeadSec == sec,
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(ttsPreAlertLeadSec: sec),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: const [
                  ('id-ID', 'Bahasa Indonesia'),
                  ('en-US', 'English'),
                  ('CHIME_ONLY', 'Bunyi Ding Minimalis'),
                ].map((m) {
                  return ChoiceChip(
                    label: Text(m.$2, style: const TextStyle(fontSize: 11.5)),
                    selected: _draft.ttsLanguageMode == m.$1,
                    onSelected: (_) => setState(
                      () => _draft = _draft.copyWith(ttsLanguageMode: m.$1),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kecepatan Bicara TTS',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text('${_draft.ttsSpeechRate.toStringAsFixed(2)}x'),
                ],
              ),
              Slider(
                min: 0.75,
                max: 1.35,
                divisions: 12,
                value: _draft.ttsSpeechRate.clamp(0.75, 1.35),
                onChanged: (v) => setState(
                  () => _draft = _draft.copyWith(ttsSpeechRate: v),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: const [
                  ('NONE', 'Tanpa Suara Latar'),
                  ('CAFE_LOFI', 'Cafe Lo-Fi'),
                  ('RAIN_ON_WINDOW', 'Hujan Hangat'),
                  ('SLOW_BAR_JAZZ', 'Slow Bar Jazz'),
                ].map((s) {
                  return ChoiceChip(
                    label: Text(s.$2, style: const TextStyle(fontSize: 11)),
                    selected: _draft.ambientBrewSoundscape == s.$1,
                    onSelected: (_) => setState(
                      () =>
                          _draft = _draft.copyWith(ambientBrewSoundscape: s.$1),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('pro_lab_test_voice_btn'),
                onPressed: _testVoiceAssistant,
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: const Text('🔊 Tes Suara Barista'),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const Key('pro_save_lab_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: state.isSaving ? null : _save,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(
              state.isSaving
                  ? 'Menyimpan Lab Pro...'
                  : 'Simpan Pengaturan Pro Barista Lab',
            ),
          ),
        ),
      ),
    );
  }
}

class _LabCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _LabCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
