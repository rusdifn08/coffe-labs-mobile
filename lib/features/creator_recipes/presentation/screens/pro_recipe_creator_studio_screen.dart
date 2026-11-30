import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/creator_recipe_models.dart';
import '../controllers/creator_recipe_controller.dart';

class ProRecipeCreatorStudioScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const ProRecipeCreatorStudioScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<ProRecipeCreatorStudioScreen> createState() =>
      _ProRecipeCreatorStudioScreenState();
}

class _ProRecipeCreatorStudioScreenState
    extends ConsumerState<ProRecipeCreatorStudioScreen> {
  static const List<({String id, String name, String archetype})> _methods = [
    (id: 'hario_v60', name: 'Hario V60', archetype: 'POUR_OVER'),
    (id: 'kalita_wave', name: 'Kalita Wave', archetype: 'POUR_OVER'),
    (id: 'origami_dripper', name: 'Origami Dripper', archetype: 'POUR_OVER'),
    (id: 'aeropress', name: 'AeroPress', archetype: 'STEEP_RELEASE'),
    (id: 'espresso', name: 'Espresso', archetype: 'ESPRESSO'),
    (id: 'japanese_iced', name: 'Japanese Iced', archetype: 'POUR_OVER'),
  ];

  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _doseCtrl = TextEditingController(text: '15');
  final _waterCtrl = TextEditingController(text: '240');
  final _tempCtrl = TextEditingController(text: '93');
  final _micronCtrl = TextEditingController(text: '660');
  final _durationCtrl = TextEditingController(text: '165');
  final _storyCtrl = TextEditingController();

  String _methodId = 'hario_v60';
  String _methodName = 'Hario V60';
  String _archetype = 'POUR_OVER';
  bool _shareSocial = true;
  bool _publishWorld = true;

  late List<CreatorPourStepModel> _steps = const [
    CreatorPourStepModel(
      stepNum: 1,
      title: 'Blooming',
      startSec: 0,
      endSec: 40,
      pourMl: 45,
      technique: 'Spiral',
      instructionId: 'Tuang perlahan merata agar CO2 keluar.',
      ttsCueText: 'Mulai blooming empat puluh lima mililiter.',
    ),
    CreatorPourStepModel(
      stepNum: 2,
      title: 'Second Pour',
      startSec: 40,
      endSec: 105,
      pourMl: 115,
      technique: 'Center Spiral',
      instructionId: 'Tuang ritmis di tengah menjaga tinggi air.',
      ttsCueText: 'Tuangan kedua seratus lima belas mililiter.',
    ),
    CreatorPourStepModel(
      stepNum: 3,
      title: 'Final Drawdown',
      startSec: 105,
      endSec: 165,
      pourMl: 80,
      technique: 'Center',
      instructionId: 'Tuang sisa air dan swirl lembut.',
      ttsCueText: 'Tuangan akhir delapan puluh mililiter.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(creatorRecipeControllerProvider.notifier)
          .initialize(previewOnly: widget.previewOnly),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _doseCtrl.dispose();
    _waterCtrl.dispose();
    _tempCtrl.dispose();
    _micronCtrl.dispose();
    _durationCtrl.dispose();
    _storyCtrl.dispose();
    super.dispose();
  }

  double get _dose => double.tryParse(_doseCtrl.text.trim()) ?? 15.0;
  double get _water => double.tryParse(_waterCtrl.text.trim()) ?? 240.0;
  double get _stepWaterSum =>
      _steps.fold(0.0, (acc, s) => acc + s.pourMl);

  Future<void> _openAddStepDialog() async {
    final lastEnd = _steps.isEmpty ? 0 : _steps.last.endSec;
    final added = await showDialog<CreatorPourStepModel>(
      context: context,
      builder: (_) => _AddPourStepDialog(
        nextStepNum: _steps.length + 1,
        defaultStartSec: lastEnd,
      ),
    );
    if (added != null && mounted) {
      setState(() => _steps = [..._steps, added]);
    }
  }

  Future<void> _publish() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_titleCtrl.text.trim().length < 3) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Judul resep minimal 3 karakter.')),
      );
      return;
    }
    if (_archetype == 'POUR_OVER' && (_stepWaterSum - _water).abs() > 5.0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Total air tahapan (${_stepWaterSum.round()} ml) harus mendekati Total Air (${_water.round()} ml, selisih ≤5 ml).',
          ),
        ),
      );
      return;
    }

    final draft = CreatorPublishDraft(
      title: _titleCtrl.text.trim(),
      subtitleTagline: _subtitleCtrl.text.trim(),
      methodId: _methodId,
      methodDisplayName: _methodName,
      archetype: _archetype,
      coffeeDoseG: _dose,
      waterTotalMl: _water,
      primaryTempC: (int.tryParse(_tempCtrl.text.trim()) ?? 93).clamp(4, 100),
      targetGrindMicrons:
          (int.tryParse(_micronCtrl.text.trim()) ?? 660).clamp(150, 1800),
      targetDurationSec:
          (int.tryParse(_durationCtrl.text.trim()) ?? 165).clamp(15, 86400),
      pourSteps: _steps,
      storyNotes: _storyCtrl.text.trim(),
      shareToSocialCoffee: _shareSocial,
      publishToWorldRecipes: _publishWorld,
    );

    await ref.read(creatorRecipeControllerProvider.notifier).publishRecipe(draft);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CreatorRecipeState>(creatorRecipeControllerProvider, (p, next) {
      if (next.lastNotice != null && next.lastNotice != p?.lastNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.lastNotice!)),
        );
        ref.read(creatorRecipeControllerProvider.notifier).clearNotice();
      }
    });

    final state = ref.watch(creatorRecipeControllerProvider);
    final ratio = _dose > 0 ? (_water / _dose) : 15.0;
    final waterOk =
        _archetype != 'POUR_OVER' || (_stepWaterSum - _water).abs() <= 5.0;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Kreator World Recipes',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.public_rounded, color: Colors.white, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KREATOR PRO & BISNIS HUB',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFBFDBFE),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${state.myRecipes.length} Resep • Diseduh ${state.totalVerifiedBrews}x • +${state.totalCreatorExp} EXP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _CreatorCard(
            title: '1. Metode & Identitas Resep',
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _methods.map((m) {
                  return ChoiceChip(
                    label: Text(m.name, style: const TextStyle(fontSize: 11.5)),
                    selected: _methodId == m.id,
                    selectedColor: const Color(0xFFDBEAFE),
                    onSelected: (_) => setState(() {
                      _methodId = m.id;
                      _methodName = m.name;
                      _archetype = m.archetype;
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('creator_recipe_title_field'),
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Resep *',
                  hintText: 'Mis. V60 Malabar Bright Clean 2026',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _subtitleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subjudul / Catatan Biji Rekomendasi',
                  hintText: 'Cocok untuk Washed / Natural Light Roast',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CreatorCard(
            title: '2. Parameter Fisika Seduh (Validasi Otomatis)',
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _doseCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Dosis (g)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _waterCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Total Air (ml)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _tempCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Suhu (°C)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _micronCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Target Mikron (µm)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _durationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Durasi (detik)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: waterOk
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Rasio 1:${ratio.toStringAsFixed(1)} • Jumlah air step: ${_stepWaterSum.round()} / ${_water.round()} ml ${waterOk ? "(Valid ✓)" : "(Selisih > 5 ml!)"}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: waterOk
                        ? const Color(0xFF047857)
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CreatorCard(
            title: '3. Tahapan Tuang (${_steps.length} Step)',
            children: [
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_steps[i].stepNum}. ${_steps[i].title} (${_steps[i].startSec}–${_steps[i].endSec}s • ${_steps[i].pourMl.round()}ml)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_steps.length > 1)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            final next = List<CreatorPourStepModel>.from(_steps)
                              ..removeAt(i);
                            setState(() => _steps = next);
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                    ],
                  ),
                ),
              OutlinedButton.icon(
                key: const Key('creator_add_step_btn'),
                onPressed: _openAddStepDialog,
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Tambah Step Tuangan'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CreatorCard(
            title: '4. Distribusi 1-Tap & Cerita Resep',
            children: [
              TextField(
                controller: _storyCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Cerita / Tips Barista',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Bagikan Kartu ▶ Seduh ke Social Coffee Feed',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                value: _shareSocial,
                onChanged: (v) => setState(() => _shareSocial = v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Publikasikan ke World Recipes Nasional',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                value: _publishWorld,
                onChanged: (v) => setState(() => _publishWorld = v),
              ),
            ],
          ),
          if (state.myRecipes.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Resep Karya Saya',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final r in state.myRecipes)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${r.methodDisplayName} • ${r.coffeeDoseG.toStringAsFixed(0)}g/${r.waterTotalMl.toStringAsFixed(0)}ml • Diseduh ${r.verifiedBrewsCount}x',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const Key('creator_publish_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: state.isPublishing ? null : _publish,
            icon: const Icon(Icons.publish_rounded, size: 19),
            label: Text(
              state.isPublishing
                  ? 'Menerbitkan Resep...'
                  : 'Publikasikan ke World Recipes & Social',
            ),
          ),
        ),
      ),
    );
  }
}

class _CreatorCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _CreatorCard({required this.title, required this.children});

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

class _AddPourStepDialog extends StatefulWidget {
  final int nextStepNum;
  final int defaultStartSec;

  const _AddPourStepDialog({
    required this.nextStepNum,
    required this.defaultStartSec,
  });

  @override
  State<_AddPourStepDialog> createState() => _AddPourStepDialogState();
}

class _AddPourStepDialogState extends State<_AddPourStepDialog> {
  final _titleCtrl = TextEditingController(text: 'Pulse Pour');
  late final TextEditingController _startCtrl =
      TextEditingController(text: '${widget.defaultStartSec}');
  late final TextEditingController _endCtrl =
      TextEditingController(text: '${widget.defaultStartSec + 30}');
  final _mlCtrl = TextEditingController(text: '50');

  @override
  void dispose() {
    _titleCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    _mlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Step ${widget.nextStepNum}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Nama Tahapan'),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Mulai (dtk)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _endCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Selesai (dtk)'),
                ),
              ),
            ],
          ),
          TextField(
            controller: _mlCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Volume Air (ml)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final start = int.tryParse(_startCtrl.text.trim()) ?? 0;
            final end = int.tryParse(_endCtrl.text.trim()) ?? (start + 30);
            final ml = double.tryParse(_mlCtrl.text.trim()) ?? 50.0;
            Navigator.of(context).pop(
              CreatorPourStepModel(
                stepNum: widget.nextStepNum,
                title: _titleCtrl.text.trim().isEmpty
                    ? 'Tuangan'
                    : _titleCtrl.text.trim(),
                startSec: start,
                endSec: end > start ? end : start + 15,
                pourMl: ml,
              ),
            );
          },
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
