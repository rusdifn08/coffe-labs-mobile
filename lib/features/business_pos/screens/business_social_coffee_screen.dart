import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/business_pos_models.dart';
import '../../../models/social_coffee.dart';
import '../../../services/auth_service.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../services/social_service.dart';
import '../../../theme/business_theme.dart';
import '../../communities/presentation/widgets/community_club_search_sliver.dart';
import '../../social/widgets/social_post_card.dart';
import '../../social/widgets/social_threads_account_search.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../widgets/business_svg_icons.dart';

/// Workspace **Social Coffee (Business Mode)**:
/// 1) Posting & memantau linimasa dengan branding **Akun Verified Business** + tema kartu khusus
/// 2) Kustomisasi lencana Verified, tagline, tema kartu, & CTA interaktif secara live
/// 3) Pencarian Barista (Nama / Barista ID `CFL-...`) & Grup Coffee Club langsung dari mode bisnis.
class BusinessSocialCoffeeScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onNavigateToTab;

  const BusinessSocialCoffeeScreen({super.key, this.onNavigateToTab});

  @override
  ConsumerState<BusinessSocialCoffeeScreen> createState() =>
      _BusinessSocialCoffeeScreenState();
}

class _BusinessSocialCoffeeScreenState
    extends ConsumerState<BusinessSocialCoffeeScreen> {
  int _activeTab = 0; // 0 = Feed & Posting, 1 = Kustomisasi Verified, 2 = Barista & Grup
  int _directorySubTab = 0; // 0 = Akun & ID Barista, 1 = Grup & Club

  BusinessStoreConfig _storeConfig = BusinessStoreConfig.defaultBarConfig();
  List<SocialPost> _posts = [];
  bool _loadingFeed = true;
  bool _isPosting = false;
  String _currentUsername = 'coffeelabs.app';

  final TextEditingController _composerCtrl = TextEditingController();
  final TextEditingController _badgeLabelCtrl = TextEditingController();
  final TextEditingController _taglineCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _debouncedSearch = '';
  Timer? _searchDebounce;

  static const List<String> _bizSuggestedTags = [
    'VerifiedCafe',
    'SlowBar',
    'ManualBrew',
    'SingleOrigin',
    'V60',
    'PromoKafe',
    'Roastery',
  ];
  final Set<String> _selectedTags = {'VerifiedCafe', 'SlowBar'};

  static const List<({String id, String label, String badge, Color accent})>
      _badgeTiers = [
    (
      id: 'official_cafe',
      label: 'Official Cafe',
      badge: 'Official Cafe',
      accent: Color(0xFFD97706),
    ),
    (
      id: 'certified_roastery',
      label: 'Verified Roastery',
      badge: 'Verified Roastery',
      accent: Color(0xFF92400E),
    ),
    (
      id: 'slow_bar_partner',
      label: 'Slow Bar Partner',
      badge: 'Slow Bar Partner',
      accent: Color(0xFF059669),
    ),
    (
      id: 'coffee_labs_verified',
      label: 'Coffee Labs Verified',
      badge: 'Coffee Labs Verified',
      accent: Color(0xFF1D4ED8),
    ),
  ];

  static const List<({String id, String label, Color bg, Color border, Color accent})>
      _cardThemes = [
    (
      id: 'warm_gold',
      label: 'Warm Gold Verified',
      bg: Color(0xFFFFFBF2),
      border: Color(0xFFF59E0B),
      accent: Color(0xFFD97706),
    ),
    (
      id: 'espresso_signature',
      label: 'Espresso Signature',
      bg: Color(0xFFFAF5F0),
      border: Color(0xFF6B4226),
      accent: Color(0xFF4E2710),
    ),
    (
      id: 'emerald_official',
      label: 'Emerald Official',
      bg: Color(0xFFF0FDF4),
      border: Color(0xFF10B981),
      accent: Color(0xFF047857),
    ),
    (
      id: 'clean_minimal',
      label: 'Minimal Bright',
      bg: Color(0xFFFFFFFF),
      border: Color(0xFFE5D7C6),
      accent: Color(0xFF4E2710),
    ),
  ];

  static const List<({String id, String label})> _ctaOptions = [
    (id: 'cafe_profile', label: 'Profil Kafe'),
    (id: 'live_brew', label: 'Live Brew Meja'),
    (id: 'cafe_radar', label: 'Cek Radar Kafe'),
    (id: 'none', label: 'Tanpa Tombol CTA'),
  ];

  @override
  void initState() {
    super.initState();
    final social = ref.read(businessEnterpriseProvider).settings.socialProfile;
    _badgeLabelCtrl.text = social.customBadgeLabel;
    _taglineCtrl.text = social.customTagline;

    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onStoreChanged);
    SocialService.changeNotifier.addListener(_onSocialMutated);
    _loadInitialData();
  }

  @override
  void dispose() {
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onStoreChanged);
    SocialService.changeNotifier.removeListener(_onSocialMutated);
    _searchDebounce?.cancel();
    _composerCtrl.dispose();
    _badgeLabelCtrl.dispose();
    _taglineCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    _loadStoreConfig();
  }

  void _onSocialMutated() {
    _loadFeed(silent: true);
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadStoreConfig(),
      _loadCurrentUser(),
      _loadFeed(),
    ]);
  }

  Future<void> _loadStoreConfig() async {
    final cfg = await BusinessPosApiService.fetchStoreConfig();
    if (!mounted || cfg == null) return;
    setState(() => _storeConfig = cfg);
  }

  Future<void> _loadCurrentUser() async {
    final user = await AuthService.getCurrentUser();
    if (!mounted || user == null) return;
    setState(() => _currentUsername = user.username);
  }

  Future<void> _loadFeed({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _loadingFeed = true);
    }
    try {
      final list = await SocialService.getFeed(sort: 'latest');
      if (!mounted) return;
      setState(() {
        _posts = list;
        _loadingFeed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingFeed = false);
    }
  }

  BusinessPostMeta _buildMetaFromConfig(BusinessSocialProfileConfig cfg) {
    return BusinessPostMeta(
      isBusinessVerified: cfg.verifiedEnabled,
      verifiedBadgeTier: cfg.verifiedBadgeTier,
      customBadgeLabel: cfg.effectiveBadgeLabel,
      postCardTheme: cfg.postCardTheme,
      storeName: _storeConfig.storeName,
      storeTagline: cfg.customTagline.trim(),
      ctaType: cfg.postCtaType,
    );
  }

  SocialPost _buildPreviewPost(BusinessSocialProfileConfig cfg) {
    final content = _composerCtrl.text.trim().isNotEmpty
        ? _composerCtrl.text.trim()
        : 'Hari ini bar kami menyeduh single origin terbaru dengan metode V60 multi-pour. Mampir ke slow bar atau pantau seduhan live dari meja Anda!';
    return SocialPost(
      id: 'preview_biz_post',
      authorName: _storeConfig.storeName,
      authorAvatar: _storeConfig.customLogoUrl.trim().isNotEmpty
          ? _storeConfig.customLogoUrl.trim()
          : 'assets/images/characters/avatar_1.png',
      authorRole: cfg.effectiveBadgeLabel,
      authorTier: 'Business',
      customBaristaTitle: cfg.effectiveBadgeLabel,
      businessMeta: _buildMetaFromConfig(cfg),
      content: content,
      likesCount: 24,
      commentsCount: 5,
      copiesCount: 8,
      repostsCount: 3,
      tags: _selectedTags.toList(),
      isLikedByMe: false,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _publishBusinessPost() async {
    final text = _composerCtrl.text.trim();
    if (text.isEmpty || _isPosting) {
      if (text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tulis pengumuman, promo, atau cerita seduhan kafe terlebih dahulu.'),
          ),
        );
      }
      return;
    }

    setState(() => _isPosting = true);
    try {
      final cfg = ref.read(businessEnterpriseProvider).settings.socialProfile;
      final meta = _buildMetaFromConfig(cfg);
      final post = await SocialService.createPost(
        content: text,
        tags: _selectedTags.toList(),
        businessMeta: meta,
        authorName: _storeConfig.storeName,
        authorAvatar: _storeConfig.customLogoUrl.trim().isNotEmpty
          ? _storeConfig.customLogoUrl.trim()
          : 'assets/images/characters/avatar_1.png',
        authorRole: cfg.effectiveBadgeLabel,
        authorTier: 'Business',
      );
      if (!mounted) return;
      if (post != null) {
        _composerCtrl.clear();
        HapticFeedback.mediumImpact();
        setState(() {
          _posts = [post, ..._posts.where((p) => p.id != post.id)];
        });
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              backgroundColor: BusinessTheme.statusSuccess,
              content: Text(
                cfg.verifiedEnabled
                    ? 'Postingan Verified Business (${_storeConfig.storeName}) tayang di Social Coffee!'
                    : 'Postingan berhasil diterbitkan ke Social Coffee!',
              ),
            ),
          );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BusinessTheme.statusDanger,
          content: Text('Gagal memposting: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _handleCtaNavigation(SocialPost post) {
    final cta = post.businessMeta?.ctaType ?? 'cafe_profile';
    if (cta == 'live_brew') {
      widget.onNavigateToTab?.call(5);
    } else if (cta == 'cafe_radar') {
      widget.onNavigateToTab?.call(8);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entState = ref.watch(businessEnterpriseProvider);
    final socialCfg = entState.settings.socialProfile;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            BusinessSvgIcon.storeLogo(config: _storeConfig, size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Social Coffee • ${_storeConfig.storeName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (socialCfg.verifiedEnabled) ...[
                        const SizedBox(width: 5),
                        const Icon(
                          CupertinoIcons.checkmark_seal_fill,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    socialCfg.verifiedEnabled
                        ? 'Mode Bisnis Terverifikasi • ${socialCfg.effectiveBadgeLabel}'
                        : 'Mode Bisnis • Tampilan Standar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: BusinessTheme.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: socialCfg.verifiedEnabled
                    ? const Color(0xFFFEF3C7)
                    : BusinessTheme.bgDark,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: socialCfg.verifiedEnabled
                      ? const Color(0xFFF59E0B)
                      : BusinessTheme.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    socialCfg.verifiedEnabled
                        ? CupertinoIcons.checkmark_seal_fill
                        : CupertinoIcons.person_badge_plus,
                    size: 12,
                    color: socialCfg.verifiedEnabled
                        ? const Color(0xFFD97706)
                        : BusinessTheme.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    socialCfg.verifiedEnabled ? 'Verified' : 'Standard',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: socialCfg.verifiedEnabled
                          ? const Color(0xFF92400E)
                          : BusinessTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: BusinessTheme.cardBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                _buildTopTabPill(
                  index: 0,
                  key: const Key('biz_social_tab_feed'),
                  icon: CupertinoIcons.square_pencil,
                  label: 'Feed & Posting',
                ),
                const SizedBox(width: 8),
                _buildTopTabPill(
                  index: 1,
                  key: const Key('biz_social_tab_customize'),
                  icon: CupertinoIcons.checkmark_seal_fill,
                  label: 'Kustom Verified',
                ),
                const SizedBox(width: 8),
                _buildTopTabPill(
                  index: 2,
                  key: const Key('biz_social_tab_directory'),
                  icon: CupertinoIcons.search,
                  label: 'Barista & Grup',
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: BusinessTheme.borderSubtle),
          Expanded(
            child: IndexedStack(
              index: _activeTab,
              children: [
                _buildFeedAndComposerTab(socialCfg),
                _buildVerifiedCustomizationTab(socialCfg),
                _buildBaristaAndGroupsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopTabPill({
    required int index,
    required Key key,
    required IconData icon,
    required String label,
  }) {
    final active = _activeTab == index;
    return Expanded(
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: active
                ? BusinessTheme.espressoPrimary
                : BusinessTheme.bgDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active
                  ? BusinessTheme.espressoPrimary
                  : BusinessTheme.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13.5,
                color: active ? Colors.white : BusinessTheme.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : BusinessTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedAndComposerTab(BusinessSocialProfileConfig socialCfg) {
    return RefreshIndicator(
      color: BusinessTheme.espressoPrimary,
      onRefresh: _loadFeed,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BusinessTheme.cardDecoration(borderRadius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BusinessSvgIcon.storeLogo(config: _storeConfig, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _storeConfig.storeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (socialCfg.verifiedEnabled) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  CupertinoIcons.checkmark_seal_fill,
                                  size: 14,
                                  color: Color(0xFFD97706),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            socialCfg.verifiedEnabled
                                ? '${socialCfg.effectiveBadgeLabel} • Tampil khusus di feed'
                                : 'Postingan standar',
                            style: const TextStyle(
                              color: BusinessTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _activeTab = 1),
                      child: const Text(
                        'Edit Badge',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('biz_social_composer_input'),
                  controller: _composerCtrl,
                  minLines: 3,
                  maxLines: 6,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText:
                        'Bagikan rilisan beans, jadwal cupping, live brew, atau promo spesial ${_storeConfig.storeName}...',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _bizSuggestedTags.map((tag) {
                    final selected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text('#$tag'),
                      selected: selected,
                      selectedColor:
                          BusinessTheme.goldAccent.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? BusinessTheme.espressoPrimary
                            : BusinessTheme.textSecondary,
                      ),
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('biz_social_publish_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessTheme.espressoPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    onPressed: _isPosting ? null : _publishBusinessPost,
                    icon: _isPosting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(CupertinoIcons.paperplane_fill, size: 16),
                    label: Text(
                      socialCfg.verifiedEnabled
                          ? 'Terbitkan sebagai Akun Verified'
                          : 'Terbitkan ke Social Coffee',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'LINIMASA SOCIAL COFFEE',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _loadFeed,
                icon: const Icon(CupertinoIcons.refresh, size: 14),
                label: const Text('Segarkan', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_loadingFeed)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: CircularProgressIndicator(
                  color: BusinessTheme.espressoPrimary,
                ),
              ),
            )
          else if (_posts.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BusinessTheme.cardDecoration(borderRadius: 16),
              child: const Column(
                children: [
                  Icon(
                    CupertinoIcons.chat_bubble_2,
                    size: 36,
                    color: BusinessTheme.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada postingan. Jadilah kafe pertama yang menyapa komunitas!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: BusinessTheme.textMuted),
                  ),
                ],
              ),
            )
          else
            ..._posts.map(
              (post) => SocialPostCard(
                post: post,
                isOwnPost: post.authorName.toLowerCase() ==
                        _storeConfig.storeName.toLowerCase() ||
                    post.authorName.toLowerCase() ==
                        _currentUsername.toLowerCase(),
                onLike: () => SocialService.toggleLike(post),
                onComment: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Buka detail postingan atau reply lewat Social Coffee Feed.',
                      ),
                    ),
                  );
                },
                onRepost: () => SocialService.toggleRepost(post),
                onSave: () => SocialService.toggleSave(post),
                onTapBusinessCta: () => _handleCtaNavigation(post),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVerifiedCustomizationTab(BusinessSocialProfileConfig socialCfg) {
    final notifier = ref.read(businessEnterpriseProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BusinessTheme.cardDecoration(borderRadius: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                color: Colors.transparent,
                child: SwitchListTile.adaptive(
                  key: const Key('biz_social_verified_switch'),
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: BusinessTheme.espressoPrimary,
                  value: socialCfg.verifiedEnabled,
                  onChanged: (v) {
                    notifier.updateSocialProfile(
                      socialCfg.copyWith(verifiedEnabled: v),
                    );
                  },
                  title: const Text(
                    'Aktifkan Lencana Verified Business',
                    style: TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: const Text(
                    'Menampilkan centang Verified & bingkai khusus agar postingan kafe tampil beda dari akun reguler.',
                    style: TextStyle(
                      color: BusinessTheme.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              const Divider(height: 18),
              const Text(
                'TIPE LENCANA VERIFIED',
                style: TextStyle(
                  color: BusinessTheme.goldAccent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _badgeTiers.map((tier) {
                  final active = socialCfg.verifiedBadgeTier == tier.id;
                  return ChoiceChip(
                    key: Key('biz_social_tier_${tier.id}'),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.checkmark_seal_fill,
                          size: 13,
                          color: active ? Colors.white : tier.accent,
                        ),
                        const SizedBox(width: 5),
                        Text(tier.label),
                      ],
                    ),
                    selected: active,
                    selectedColor: BusinessTheme.espressoPrimary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : BusinessTheme.textLight,
                    ),
                    onSelected: (_) {
                      _badgeLabelCtrl.text = tier.badge;
                      notifier.updateSocialProfile(
                        socialCfg.copyWith(
                          verifiedBadgeTier: tier.id,
                          customBadgeLabel: tier.badge,
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('biz_social_badge_label_input'),
                controller: _badgeLabelCtrl,
                decoration: InputDecoration(
                  labelText: 'Label Lencana Custom',
                  hintText: 'Official Cafe / Verified Roastery / Slow Bar Partner',
                  filled: true,
                  fillColor: BusinessTheme.bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) {
                  notifier.updateSocialProfile(
                    socialCfg.copyWith(customBadgeLabel: v),
                  );
                },
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('biz_social_tagline_input'),
                controller: _taglineCtrl,
                decoration: InputDecoration(
                  labelText: 'Tagline Kafe di Kartu Postingan',
                  hintText: 'Brewed Fresh Daily • Slow Bar & Specialty',
                  filled: true,
                  fillColor: BusinessTheme.bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) {
                  notifier.updateSocialProfile(
                    socialCfg.copyWith(customTagline: v),
                  );
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'TEMA KARTU POSTINGAN KHUSUS BISNIS',
                style: TextStyle(
                  color: BusinessTheme.goldAccent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _cardThemes.map((t) {
                  final active = socialCfg.postCardTheme == t.id;
                  return InkWell(
                    key: Key('biz_social_theme_${t.id}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      notifier.updateSocialProfile(
                        socialCfg.copyWith(postCardTheme: t.id),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: t.bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? t.accent : t.border,
                          width: active ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: t.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: t.accent,
                            ),
                          ),
                          if (active) ...[
                            const SizedBox(width: 5),
                            Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              size: 13,
                              color: t.accent,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'TOMBOL AKSI (CTA) POSTINGAN',
                style: TextStyle(
                  color: BusinessTheme.goldAccent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _ctaOptions.map((c) {
                  final active = socialCfg.postCtaType == c.id;
                  return ChoiceChip(
                    label: Text(c.label),
                    selected: active,
                    selectedColor: BusinessTheme.espressoPrimary,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : BusinessTheme.textLight,
                    ),
                    onSelected: (_) {
                      notifier.updateSocialProfile(
                        socialCfg.copyWith(postCtaType: c.id),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('biz_social_save_branding_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BusinessTheme.espressoPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    notifier.updateSocialProfile(
                      socialCfg.copyWith(
                        customBadgeLabel: _badgeLabelCtrl.text.trim(),
                        customTagline: _taglineCtrl.text.trim(),
                      ),
                    );
                    HapticFeedback.selectionClick();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: BusinessTheme.statusSuccess,
                        content: Text(
                          'Identitas Verified & Tema Social Coffee tersimpan!',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(CupertinoIcons.checkmark_shield_fill, size: 16),
                  label: const Text(
                    'Simpan Kustomisasi Verified',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'PRATINJAU KARTU POSTINGAN DI FEED PENGGUNA',
          style: TextStyle(
            color: BusinessTheme.goldAccent,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SocialPostCard(
            key: const Key('biz_social_live_preview_card'),
            post: _buildPreviewPost(socialCfg),
            isOwnPost: true,
            onLike: () {},
            onComment: () {},
          ),
        ),
      ],
    );
  }

  Widget _buildBaristaAndGroupsTab() {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  key: const Key('biz_social_directory_search_input'),
                  controller: _searchCtrl,
                  onChanged: (v) {
                    setState(() => _searchQuery = v);
                    _searchDebounce?.cancel();
                    _searchDebounce = Timer(
                      const Duration(milliseconds: 160),
                      () {
                        if (mounted) {
                          setState(() => _debouncedSearch = v.trim());
                        }
                      },
                    );
                  },
                  decoration: InputDecoration(
                    hintText: _directorySubTab == 0
                        ? 'Cari barista, @username, atau ID (CFL-...)...'
                        : 'Cari Grup / Coffee Club atau ID...',
                    prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(CupertinoIcons.clear_circled_solid, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              _searchDebounce?.cancel();
                              setState(() {
                                _searchQuery = '';
                                _debouncedSearch = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: BusinessTheme.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Akun & ID Barista')),
                        selected: _directorySubTab == 0,
                        onSelected: (_) => setState(() => _directorySubTab = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Grup / Coffee Club')),
                        selected: _directorySubTab == 1,
                        onSelected: (_) => setState(() => _directorySubTab = 1),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_directorySubTab == 0)
          SocialThreadsAccountSearchView(
            liveQuery: _searchQuery,
            networkQuery: _debouncedSearch,
            currentUsername: _currentUsername,
            fallbackPosts: _posts,
            hasProviderScope: true,
          )
        else
          CommunityClubSearchSliver(
            searchQuery: _debouncedSearch.isNotEmpty ? _debouncedSearch : _searchQuery,
          ),
      ],
    );
  }
}
