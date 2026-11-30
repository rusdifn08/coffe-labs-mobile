import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/entitlements/entitlement_matrix.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../seller_store/data/services/adaptive_photo_compressor_service.dart';
import '../../../seller_store/domain/seller_store_models.dart';
import '../../domain/pro_studio_models.dart';
import '../controllers/pro_studio_controller.dart';
import '../widgets/social_identity_avatar_and_badge.dart';

class ProProfileIdentityStudioScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const ProProfileIdentityStudioScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<ProProfileIdentityStudioScreen> createState() =>
      _ProProfileIdentityStudioScreenState();
}

class _ProProfileIdentityStudioScreenState
    extends ConsumerState<ProProfileIdentityStudioScreen> {
  final _titleCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _igCtrl = TextEditingController();
  final _tiktokCtrl = TextEditingController();
  final _youtubeCtrl = TextEditingController();

  String _iconKey = 'sparkles';
  String _themeId = 'SAPPHIRE_CLASSIC';
  bool _showGear = true;
  List<String> _gearList = [
    'Comandante C40 MK4',
    'Hario V60 Ceramic',
    'Timemore Black Mirror',
  ];
  CompressedMediaResult? _avatarMedia;
  CompressedMediaResult? _bannerMedia;
  bool _compressing = false;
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
    _titleCtrl.dispose();
    _bioCtrl.dispose();
    _igCtrl.dispose();
    _tiktokCtrl.dispose();
    _youtubeCtrl.dispose();
    super.dispose();
  }

  void _syncOnce(ProStudioState state) {
    if (_hydrated) return;
    final id = state.identity;
    _titleCtrl.text = id.customBaristaTitle ?? 'Barista Profesional';
    _bioCtrl.text = id.bio;
    _igCtrl.text = id.instagramHandle;
    _tiktokCtrl.text = id.tiktokHandle;
    _youtubeCtrl.text = id.youtubeHandle;
    _iconKey = id.customTitleIcon;
    _themeId = id.profileTheme;
    _showGear = id.showGearOnProfile;
    if (id.showcaseGear.isNotEmpty) {
      _gearList = List<String>.from(id.showcaseGear);
    }
    _hydrated = true;
  }

  Future<void> _pickMedia(SellerAssetBudget budget, bool isAvatar) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _compressing = true);
    try {
      final raw = await picked.readAsBytes();
      final res =
          await AdaptivePhotoCompressorService.compressBytes(raw, budget);
      if (!mounted) return;
      setState(() {
        if (isAvatar) {
          _avatarMedia = res;
        } else {
          _bannerMedia = res;
          _themeId = 'CUSTOM_PHOTO_BANNER';
        }
      });
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal mengompres media WebP: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _openAddGearDialog() async {
    final added = await showDialog<String>(
      context: context,
      builder: (_) => const _AddGearDialog(),
    );
    if (added != null && added.isNotEmpty && mounted) {
      setState(() => _gearList.add(added));
    }
  }

  Future<void> _save(ProStudioState state) async {
    final ctrl = ref.read(proStudioControllerProvider.notifier);
    var avatar = _avatarMedia;
    var banner = _bannerMedia;
    if (avatar != null && avatar.uploadedUrl == null) {
      avatar = await ctrl.uploadIfLive(avatar, SellerAssetBudget.proAvatar);
    }
    if (banner != null && banner.uploadedUrl == null) {
      banner = await ctrl.uploadIfLive(banner, SellerAssetBudget.proBanner);
    }
    final next = state.identity.copyWith(
      customBaristaTitle: _titleCtrl.text.trim(),
      customTitleIcon: _iconKey,
      profileTheme: _themeId,
      bio: _bioCtrl.text.trim(),
      instagramHandle: _igCtrl.text.trim(),
      tiktokHandle: _tiktokCtrl.text.trim(),
      youtubeHandle: _youtubeCtrl.text.trim(),
      showcaseGear: List<String>.from(_gearList),
      showGearOnProfile: _showGear,
      avatarUrl: avatar?.uploadedUrl ?? state.identity.avatarUrl,
      avatarPublicId: avatar?.publicId ?? state.identity.avatarPublicId,
      avatarBlurHash: avatar?.blurHash ?? state.identity.avatarBlurHash,
      bannerUrl: banner?.uploadedUrl ?? state.identity.bannerUrl,
      bannerPublicId: banner?.publicId ?? state.identity.bannerPublicId,
      bannerBlurHash: banner?.blurHash ?? state.identity.bannerBlurHash,
    );
    await ctrl.saveIdentity(next);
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
    final auth = ref.watch(authControllerProvider).value;
    final tier = (auth?.isBusiness ?? false) || (auth?.isAdmin ?? false)
        ? AccountTier.business
        : AccountTier.pro;
    _syncOnce(state);

    final themeObj = kProfileThemePresets.firstWhere(
      (t) => t.id == _themeId,
      orElse: () => kProfileThemePresets[1],
    );
    final displayName =
        (auth?.fullName.isNotEmpty ?? false) ? auth!.fullName : 'Barista Anda';

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Studio Identitas & Profil Sosial',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            if (state.previewOnly)
              const Text(
                'Mode Pratinjau • Pro / Business',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          _buildLivePreviewCard(
            displayName: displayName,
            tier: tier,
            themeObj: themeObj,
            state: state,
          ),
          const SizedBox(height: 14),
          _StudioCard(
            title: '1. Custom Barista Title & Ikon (Maks 32 Karakter)',
            children: [
              TextField(
                key: const Key('pro_custom_title_field'),
                controller: _titleCtrl,
                maxLength: 32,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Gelar Kustom di Social Coffee',
                  hintText: 'Mis. Barista Profesional atau Hanya Tukang Kopi',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kPresetBaristaTitles
                    .take(6)
                    .map(
                      (preset) => ActionChip(
                        label: Text(
                          preset,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () {
                          setState(() => _titleCtrl.text = preset);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pilih Ikon Mini Title',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kTitleIcons
                    .map(
                      (ic) => ChoiceChip(
                        label: Text(ic.glyph),
                        selected: _iconKey == ic.key,
                        selectedColor: const Color(0xFFDBEAFE),
                        onSelected: (_) => setState(() => _iconKey = ic.key),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StudioCard(
            title: '2. Foto Profil Asli, Banner & Tema Social',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _compressing
                        ? null
                        : () => _pickMedia(SellerAssetBudget.proAvatar, true),
                    icon: const Icon(Icons.face_retouching_natural, size: 17),
                    label: const Text('Foto Profil (≤40KB WebP)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _compressing
                        ? null
                        : () => _pickMedia(SellerAssetBudget.proBanner, false),
                    icon: const Icon(Icons.panorama_outlined, size: 17),
                    label: const Text('Banner Profil (≤75KB WebP)'),
                  ),
                ],
              ),
              if (_avatarMedia != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Avatar terkompres: ${_avatarMedia!.formattedBadge}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ],
              if (_bannerMedia != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Banner terkompres: ${_bannerMedia!.formattedBadge}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                'Tema Latar Profil',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kProfileThemePresets.map((preset) {
                  final locked =
                      preset.businessOnly && tier != AccountTier.business;
                  return ChoiceChip(
                    label: Text(
                      locked ? '🔒 ${preset.label}' : preset.label,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _themeId == preset.id,
                    onSelected: locked
                        ? null
                        : (_) => setState(() => _themeId = preset.id),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StudioCard(
            title: '3. Bio Barista, Social Links & My Gear Showcase',
            children: [
              TextField(
                controller: _bioCtrl,
                maxLength: 300,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Bio Profil',
                  hintText: 'Ceritakan spesialisasi seduhan atau roastery Anda...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _igCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instagram',
                        hintText: '@username',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _tiktokCtrl,
                      decoration: const InputDecoration(
                        labelText: 'TikTok',
                        hintText: '@username',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tampilkan My Gear di Profil Social',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    value: _showGear,
                    onChanged: (v) => setState(() => _showGear = v),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final g in _gearList)
                    Chip(
                      label: Text(g, style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () => setState(() => _gearList.remove(g)),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 15),
                    label: const Text('Tambah Gear'),
                    onPressed: _openAddGearDialog,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const Key('pro_save_identity_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: state.isSaving ? null : () => _save(state),
            icon: const Icon(Icons.verified_user_rounded, size: 18),
            label: Text(
              state.isSaving
                  ? 'Menyimpan Identitas...'
                  : 'Simpan Identitas Social Coffee',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLivePreviewCard({
    required String displayName,
    required AccountTier tier,
    required ProfileThemePresetOption themeObj,
    required ProStudioState state,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: tier == AccountTier.business
              ? const Color(0xFFF59E0B)
              : const Color(0xFF93C5FD),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 54,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(17)),
              gradient: LinearGradient(
                colors: themeObj.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            alignment: Alignment.bottomLeft,
            child: Text(
              'PRATINJAU KARTU SOCIAL COFFEE (${tier.label.toUpperCase()})',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: themeObj.id == 'STANDARD_CREAM'
                    ? AppTheme.primaryBrown
                    : Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SocialIdentityAvatarAndBadge(
                  displayName: displayName,
                  avatarUrl: state.identity.avatarUrl,
                  tier: tier,
                  customTitle: _titleCtrl.text.trim(),
                  titleIconKey: _iconKey,
                ),
                if (_bioCtrl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _bioCtrl.text.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
                if (_showGear && _gearList.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _gearList
                        .take(3)
                        .map(
                          (g) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCream,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '⚙️ $g',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryBrown,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _StudioCard({required this.title, required this.children});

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

class _AddGearDialog extends StatefulWidget {
  const _AddGearDialog();

  @override
  State<_AddGearDialog> createState() => _AddGearDialogState();
}

class _AddGearDialogState extends State<_AddGearDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Alat Seduh (My Gear)'),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(
          labelText: 'Nama Grinder / Dripper / Ketel',
          hintText: 'Mis. Fellow Stagg EKG',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final t = _ctrl.text.trim();
            if (t.isEmpty) return;
            Navigator.of(context).pop(t);
          },
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
