import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show VoidCallback, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../../../services/business_pos_api_service.dart';
import '../../../live_brew/data/live_brew_v2_api_service.dart';
import '../../../live_brew/domain/live_brew_mirror_models.dart';
import '../../../live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import '../../../review_studio/domain/review_studio_models.dart';
import '../../../review_studio/presentation/controllers/review_studio_controller.dart';
import '../../../seller_store/data/services/adaptive_photo_compressor_service.dart';
import '../../../seller_store/domain/seller_store_models.dart';
import '../../domain/table_qr_suite_models.dart';

class TableQrSuiteState {
  final TableQrSuiteConfig config;
  final bool isSyncing;
  final bool isExporting;
  final String? statusMessage;
  final String? errorMessage;

  const TableQrSuiteState({
    required this.config,
    this.isSyncing = false,
    this.isExporting = false,
    this.statusMessage,
    this.errorMessage,
  });

  TableQrSuiteState copyWith({
    TableQrSuiteConfig? config,
    bool? isSyncing,
    bool? isExporting,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TableQrSuiteState(
      config: config ?? this.config,
      isSyncing: isSyncing ?? this.isSyncing,
      isExporting: isExporting ?? this.isExporting,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final tableQrSuiteProvider =
    NotifierProvider<TableQrSuiteController, TableQrSuiteState>(
  TableQrSuiteController.new,
);

class TableQrSuiteController extends Notifier<TableQrSuiteState> {
  static const String _prefsKey = 'table_qr_suite_config_v1';
  bool _disposed = false;
  bool _syncingUnified = false;
  VoidCallback? _storeConfigListener;

  static bool _isPlaceholderCafeName(String raw) {
    final low = raw.trim().toLowerCase();
    return low.isEmpty ||
        low.contains('bisnis123') ||
        low == 'caffee labs slow bar' ||
        low == 'caffee labs' ||
        low == 'caffee labs bar' ||
        low == 'caffee labs bar & roastery' ||
        low == 'coffee labs slow bar' ||
        low == 'coffee labs' ||
        low == 'coffee labs bar' ||
        low == 'coffee labs bar & roastery';
  }

  static String _pickPreferredCafeName({
    required String candidate,
    required String current,
    String storeName = '',
  }) {
    final cleanStore = storeName.trim();
    final cleanCand = candidate.trim();
    final cleanCurr = current.trim();
    if (!_isPlaceholderCafeName(cleanStore)) {
      return cleanStore;
    }
    if (!_isPlaceholderCafeName(cleanCurr) &&
        _isPlaceholderCafeName(cleanCand)) {
      return cleanCurr;
    }
    if (!_isPlaceholderCafeName(cleanCand)) {
      return cleanCand;
    }
    if (!_isPlaceholderCafeName(cleanCurr)) {
      return cleanCurr;
    }
    return 'Caffee Labs Slow Bar';
  }

  @override
  TableQrSuiteState build() {
    _disposed = false;
    final isFlutterTest =
        !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

    if (!isFlutterTest) {
      _storeConfigListener = () {
        if (_disposed) return;
        syncStoreBrandingFromSettings();
      };
      BusinessPosApiService.storeConfigChangeNotifier
          .addListener(_storeConfigListener!);
    }
    ref.onDispose(() {
      _disposed = true;
      if (_storeConfigListener != null) {
        BusinessPosApiService.storeConfigChangeNotifier
            .removeListener(_storeConfigListener!);
      }
    });

    ref.listen<UnifiedQrPrintConfig>(unifiedQrPrintProvider, (prev, next) {
      if (_disposed || _syncingUnified) return;
      applyUnifiedPrintConfig(next);
    });

    if (!isFlutterTest) {
      ref.listen<ReviewStudioState>(reviewStudioProvider, (prev, next) {
        if (_disposed) return;
        final d = next.draft;
        final pd = prev?.draft;
        if (pd != null &&
            d.cafeDisplayName == pd.cafeDisplayName &&
            d.activeQrUrl == pd.activeQrUrl &&
            d.wifiSsid == pd.wifiSsid &&
            d.wifiPassword == pd.wifiPassword &&
            d.instagramHandle == pd.instagramHandle) {
          return;
        }
        _mergeReviewDraft(d);
      });

      ref.listen<LiveBrewMirrorState>(liveBrewMirrorProvider, (prev, next) {
        if (_disposed) return;
        final changedSeats = prev?.seats != next.seats;
        final changedBranding = prev?.branding != next.branding;
        if (!changedSeats && !changedBranding) return;
        _mergeLiveBrewWorkspace(branding: next.branding, seats: next.seats);
      });
    }

    Future.microtask(() async {
      await _loadFromPrefs();
      if (_disposed) return;
      if (!isFlutterTest) {
        _mergeLocalCafeProviders();
        await syncFromCafeModules(silent: true);
      }
    });
    return TableQrSuiteState(config: TableQrSuiteConfig.defaults());
  }

  Future<void> syncStoreBrandingFromSettings() async {
    try {
      final storeCfg = await BusinessPosApiService.fetchStoreConfig();
      if (_disposed || storeCfg == null) return;
      final storeName = storeCfg.storeName.trim();
      if (_isPlaceholderCafeName(storeName)) return;
      final current = state.config;
      final explicitSlug = storeCfg.cafeSlug.trim();
      final nextSlug = (explicitSlug.length >= 2 &&
              !_isPlaceholderCafeName(explicitSlug))
          ? sanitizeTableSlug(explicitSlug)
          : sanitizeTableSlug(storeName);
      if (current.cafeDisplayName == storeName && current.cafeSlug == nextSlug) {
        return;
      }
      final next = current.copyWith(
        cafeDisplayName: storeName,
        cafeSlug: nextSlug,
      );
      state = state.copyWith(config: next);
      await _saveToPrefs(next);
    } catch (_) {}
  }

  /// Pembaruan eksplisit dari dialog Profil Toko (mendukung opsi `Link Tetap` vs `Re-Link & Save`).
  Future<void> applyStoreProfileIdentity({
    required String cafeDisplayName,
    required String cafeSlug,
  }) async {
    final cleanName = cafeDisplayName.trim();
    if (cleanName.isEmpty || _isPlaceholderCafeName(cleanName)) return;
    final cleanSlug = sanitizeTableSlug(
      cafeSlug.trim().isNotEmpty ? cafeSlug.trim() : cleanName,
    );
    final current = state.config;
    final next = current.copyWith(
      cafeDisplayName: cleanName,
      cafeSlug: cleanSlug,
    );
    state = state.copyWith(config: next);
    await _saveToPrefs(next);
  }

  void _mergeReviewDraft(ReviewStudioCardConfig draft) {
    final current = state.config;
    final preferredName = _pickPreferredCafeName(
      candidate: draft.cafeDisplayName,
      current: current.cafeDisplayName,
    );
    final next = current.copyWith(
      cafeDisplayName: preferredName,
      cafeSlug: preferredName != current.cafeDisplayName
          ? sanitizeTableSlug(preferredName)
          : current.cafeSlug,
      googleReviewUrl: draft.activeQrUrl.trim().isNotEmpty
          ? draft.activeQrUrl.trim()
          : current.googleReviewUrl,
      wifiSsid: draft.wifiSsid.trim().isNotEmpty
          ? draft.wifiSsid.trim()
          : current.wifiSsid,
      wifiPassword: draft.wifiPassword.trim().isNotEmpty
          ? draft.wifiPassword.trim()
          : current.wifiPassword,
      instagramHandle: draft.instagramHandle.trim().isNotEmpty
          ? draft.instagramHandle.trim()
          : current.instagramHandle,
    );
    if (next.toJsonString() != current.toJsonString()) {
      state = state.copyWith(config: next);
      _saveToPrefs(next);
    }
  }

  void _mergeLiveBrewWorkspace({
    BusinessBrandingModel? branding,
    List<CafeSeatModel>? seats,
  }) {
    final current = state.config;
    final mappedSeats = (seats ?? const [])
        .map(
          (s) => TableQrSeatItem(
            seatLabel: s.seatLabel,
            seatSlug: s.seatSlug,
            zoneArea: s.zoneArea,
          ),
        )
        .toList();
    final safeSeatIdx = mappedSeats.isNotEmpty
        ? current.selectedSeatIndex.clamp(0, mappedSeats.length - 1)
        : current.selectedSeatIndex;

    final nextName = _pickPreferredCafeName(
      candidate: branding?.cafeDisplayName ?? '',
      current: current.cafeDisplayName,
    );
    final candSlug = branding?.cafeSlug.trim() ?? '';
    final nextSlug = (candSlug.isNotEmpty &&
            !candSlug.toLowerCase().contains('bisnis123') &&
            nextName == branding?.cafeDisplayName.trim())
        ? sanitizeTableSlug(candSlug)
        : sanitizeTableSlug(nextName);

    final next = current.copyWith(
      cafeDisplayName: nextName,
      cafeSlug: nextSlug,
      seats: mappedSeats.isNotEmpty ? mappedSeats : current.seats,
      selectedSeatIndex: safeSeatIdx,
    );
    if (next.toJsonString() != current.toJsonString()) {
      state = state.copyWith(config: next);
      _saveToPrefs(next);
    }
  }

  void _mergeLocalCafeProviders() {
    try {
      _mergeReviewDraft(ref.read(reviewStudioProvider).draft);
    } catch (_) {}
    try {
      final lb = ref.read(liveBrewMirrorProvider);
      if (lb.branding != null || lb.seats.isNotEmpty) {
        _mergeLiveBrewWorkspace(branding: lb.branding, seats: lb.seats);
      }
    } catch (_) {}
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.trim().isEmpty || _disposed) return;
      final map = jsonDecode(raw);
      if (map is Map && !_disposed) {
        state = state.copyWith(
          config: TableQrSuiteConfig.fromJson(Map<String, dynamic>.from(map)),
        );
      }
    } catch (_) {
      // Ignore corrupt cache safely.
    }
  }

  Future<void> _saveToPrefs(TableQrSuiteConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, config.toJsonString());
    } catch (_) {
      // Non-fatal persistence failure.
    }
  }

  void _pushUnifiedSync(TableQrSuiteConfig config) {
    _syncingUnified = true;
    try {
      ref.read(unifiedQrPrintProvider.notifier).syncFromExternal(
            widthMm: config.widthMm,
            heightMm: config.heightMm,
            includeBleedAndCropMarks: config.includeBleedCropMarks,
          );
    } finally {
      _syncingUnified = false;
    }
  }

  static TableQrPrintSizePreset _matchTablePreset(double wMm, double hMm) {
    for (final p in TableQrPrintSizePreset.values) {
      if (p == TableQrPrintSizePreset.custom) continue;
      if ((p.widthMm - wMm).abs() < 0.6 && (p.heightMm - hMm).abs() < 0.6) {
        return p;
      }
    }
    return TableQrPrintSizePreset.custom;
  }

  void applyUnifiedPrintConfig(UnifiedQrPrintConfig unified) {
    final preset = _matchTablePreset(unified.widthMm, unified.heightMm);
    final nextArrangement = preset != TableQrPrintSizePreset.custom
        ? preset.recommendedArrangement
        : (unified.widthMm > unified.heightMm * 1.1
            ? TableQrLayoutArrangement.threeColumnsHorizontal
            : TableQrLayoutArrangement.oneFeaturedTwoSecondary);
    final nextCfg = state.config.copyWith(
      sizePreset: preset,
      widthMm: unified.widthMm.clamp(35.0, 420.0),
      heightMm: unified.heightMm.clamp(35.0, 594.0),
      includeBleedCropMarks: unified.includeBleedAndCropMarks,
      arrangement: nextArrangement,
    );
    if ((nextCfg.widthMm - state.config.widthMm).abs() < 0.05 &&
        (nextCfg.heightMm - state.config.heightMm).abs() < 0.05 &&
        nextCfg.includeBleedCropMarks == state.config.includeBleedCropMarks &&
        nextCfg.sizePreset == state.config.sizePreset) {
      return;
    }
    state = state.copyWith(config: nextCfg);
    _saveToPrefs(nextCfg);
  }

  void updateConfig(TableQrSuiteConfig next, {String? status}) {
    final sizeOrBleedChanged =
        (next.widthMm - state.config.widthMm).abs() >= 0.05 ||
            (next.heightMm - state.config.heightMm).abs() >= 0.05 ||
            next.includeBleedCropMarks != state.config.includeBleedCropMarks;
    state = state.copyWith(
      config: next,
      statusMessage: status,
      clearStatus: status == null,
      clearError: true,
    );
    _saveToPrefs(next);
    if (sizeOrBleedChanged) {
      _pushUnifiedSync(next);
    }
  }

  void selectTheme(TableQrSuiteTheme theme, {bool resetCustomAccent = true}) {
    updateConfig(
      state.config.copyWith(
        theme: theme,
        clearCustomAccent: resetCustomAccent,
      ),
    );
  }

  void selectArrangement(TableQrLayoutArrangement arrangement) {
    updateConfig(state.config.copyWith(arrangement: arrangement));
  }

  void selectFeaturedQr(TableQrKind kind) {
    updateConfig(state.config.copyWith(featuredQr: kind));
  }

  void toggleQr(TableQrKind kind) {
    final current = List<TableQrKind>.from(state.config.activeQrs);
    if (current.contains(kind)) {
      if (current.length <= 1) {
        state = state.copyWith(
          errorMessage: 'Minimal 1 QR Code harus tetap aktif pada kartu.',
          clearStatus: true,
        );
        return;
      }
      current.remove(kind);
    } else {
      current.add(kind);
    }
    var nextFeatured = state.config.featuredQr;
    if (!current.contains(nextFeatured)) {
      nextFeatured = current.first;
    }
    updateConfig(
      state.config.copyWith(
        enabledQrs: current,
        featuredQr: nextFeatured,
      ),
    );
  }

  void selectSizePreset(
    TableQrPrintSizePreset preset, {
    bool applyRecommendedArrangement = true,
  }) {
    final nextArrangement = applyRecommendedArrangement &&
            preset != TableQrPrintSizePreset.custom
        ? preset.recommendedArrangement
        : state.config.arrangement;

    updateConfig(
      state.config.copyWith(
        sizePreset: preset,
        widthMm: preset.widthMm,
        heightMm: preset.heightMm,
        arrangement: nextArrangement,
      ),
    );
  }

  void updateCustomDimensions({
    required double widthMm,
    required double heightMm,
  }) {
    final w = widthMm.clamp(35.0, 420.0);
    final h = heightMm.clamp(35.0, 594.0);
    updateConfig(
      state.config.copyWith(
        sizePreset: TableQrPrintSizePreset.custom,
        widthMm: w,
        heightMm: h,
      ),
    );
  }

  void swapOrientation() {
    final nextW = state.config.heightMm;
    final nextH = state.config.widthMm;
    final preset = _matchTablePreset(nextW, nextH);
    final nextArrangement = preset != TableQrPrintSizePreset.custom
        ? preset.recommendedArrangement
        : (nextW > nextH * 1.1
            ? TableQrLayoutArrangement.threeColumnsHorizontal
            : TableQrLayoutArrangement.oneFeaturedTwoSecondary);
    updateConfig(
      state.config.copyWith(
        sizePreset: preset,
        widthMm: nextW.clamp(35.0, 420.0),
        heightMm: nextH.clamp(35.0, 594.0),
        arrangement: nextArrangement,
      ),
    );
  }

  void selectSeat(int index) {
    if (index < 0 || index >= state.config.seats.length) return;
    updateConfig(state.config.copyWith(selectedSeatIndex: index));
  }

  void addSeat({
    required String seatLabel,
    String zoneArea = 'Indoor',
  }) {
    final trimmed = seatLabel.trim();
    if (trimmed.isEmpty) return;
    final slug = sanitizeTableSlug(trimmed);
    final updated = List<TableQrSeatItem>.from(state.config.seats);
    final existingIdx = updated.indexWhere((e) => e.seatSlug == slug);
    if (existingIdx >= 0) {
      updateConfig(
        state.config.copyWith(selectedSeatIndex: existingIdx),
        status: '$trimmed dipilih.',
      );
      return;
    }
    updated.add(
      TableQrSeatItem(
        seatLabel: trimmed,
        seatSlug: slug,
        zoneArea: zoneArea.trim().isEmpty ? 'Indoor' : zoneArea.trim(),
      ),
    );
    updateConfig(
      state.config.copyWith(
        seats: updated,
        selectedSeatIndex: updated.length - 1,
      ),
      status: '$trimmed ditambahkan.',
    );
  }

  void removeSeat(int index) {
    if (state.config.seats.length <= 1 ||
        index < 0 ||
        index >= state.config.seats.length) {
      return;
    }
    final updated = List<TableQrSeatItem>.from(state.config.seats)
      ..removeAt(index);
    final safeIdx =
        state.config.selectedSeatIndex.clamp(0, updated.length - 1);
    updateConfig(
      state.config.copyWith(
        seats: updated,
        selectedSeatIndex: safeIdx,
      ),
    );
  }

  void generateBatchSeats({
    String prefix = 'Meja',
    int startNumber = 1,
    required int count,
    String zoneArea = 'Indoor',
  }) {
    final safeCount = count.clamp(1, 50);
    final safeStart = startNumber.clamp(1, 500);
    final cleanPrefix = prefix.trim().isEmpty ? 'Meja' : prefix.trim();
    final cleanZone = zoneArea.trim().isEmpty ? 'Indoor' : zoneArea.trim();

    final generated = <TableQrSeatItem>[];
    for (var i = 0; i < safeCount; i++) {
      final numVal = safeStart + i;
      final padded = numVal.toString().padLeft(2, '0');
      final label = '$cleanPrefix $padded';
      generated.add(
        TableQrSeatItem(
          seatLabel: label,
          seatSlug: sanitizeTableSlug(label),
          zoneArea: cleanZone,
        ),
      );
    }
    updateConfig(
      state.config.copyWith(
        seats: generated,
        selectedSeatIndex: 0,
      ),
      status: '$safeCount meja ($cleanPrefix $safeStart..${safeStart + safeCount - 1}) siap dicetak!',
    );
  }

  void applyGoogleReviewLinkInput(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return;

    final resolved = ReviewStudioCardConfig.tryExtractDirectLocally(trimmed);
    if (resolved != null) {
      updateConfig(
        state.config.copyWith(googleReviewUrl: resolved.directReviewUrl),
        status: 'Link Google Review terdeteksi (${resolved.placeId}).',
      );
      return;
    }

    if (trimmed.startsWith('https://') || trimmed.startsWith('http://')) {
      updateConfig(
        state.config.copyWith(googleReviewUrl: trimmed),
        status: 'Link Google Review diperbarui.',
      );
      return;
    }

    state = state.copyWith(
      errorMessage: 'Masukkan URL valid yang diawali https://',
      clearStatus: true,
    );
  }

  /// Compresses an uploaded logo via [AdaptivePhotoCompressorService] (1:1 aspect crop),
  /// then transcodes to compact JPEG so `pw.MemoryImage` renders reliably in vector PDF.
  Future<void> setCompressedLogoFromRawBytes(Uint8List rawBytes) async {
    try {
      final compressed = await AdaptivePhotoCompressorService.compressBytes(
        rawBytes,
        SellerAssetBudget.storeLogo,
      );
      final decoded = img.decodeImage(Uint8List.fromList(compressed.webpBytes)) ??
          img.decodeImage(rawBytes);
      if (decoded == null) {
        throw StateError('Format gambar logo tidak dikenali.');
      }
      final jpgBytes = img.encodeJpg(decoded, quality: 88);
      updateConfig(
        state.config.copyWith(logoBase64: base64Encode(jpgBytes)),
        status:
            'Logo kafe dikompresi (${(jpgBytes.length / 1024).toStringAsFixed(1)} KB).',
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Gagal memproses logo: $e',
        clearStatus: true,
      );
    }
  }

  void clearLogo() {
    updateConfig(state.config.copyWith(clearLogo: true), status: 'Logo dihapus.');
  }

  void resetToDefaults() {
    updateConfig(
      TableQrSuiteConfig.defaults(),
      status: 'Desain dikembalikan ke standar Caffee Labs.',
    );
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearStatus: true);
  }

  void setExporting(bool value) {
    state = state.copyWith(isExporting: value);
  }

  /// Pulls cafe branding, Live Brew & Waiter Call seats, and Google Review config
  /// from the existing Business Suite modules automatically or on demand.
  Future<void> syncFromCafeModules({bool silent = false}) async {
    if (_disposed) return;
    if (!silent) {
      state = state.copyWith(
        isSyncing: true,
        clearError: true,
        clearStatus: true,
      );
    }

    var next = state.config;
    var syncedReview = false;
    var syncedWorkspace = false;

    try {
      final reviewDraft = ref.read(reviewStudioProvider).draft;
      final preferredName = _pickPreferredCafeName(
        candidate: reviewDraft.cafeDisplayName,
        current: next.cafeDisplayName,
      );
      next = next.copyWith(
        cafeDisplayName: preferredName,
        cafeSlug: preferredName != next.cafeDisplayName
            ? sanitizeTableSlug(preferredName)
            : next.cafeSlug,
        googleReviewUrl: reviewDraft.activeQrUrl.isNotEmpty
            ? reviewDraft.activeQrUrl
            : next.googleReviewUrl,
        wifiSsid: reviewDraft.wifiSsid.isNotEmpty
            ? reviewDraft.wifiSsid
            : next.wifiSsid,
        wifiPassword: reviewDraft.wifiPassword.isNotEmpty
            ? reviewDraft.wifiPassword
            : next.wifiPassword,
        instagramHandle: reviewDraft.instagramHandle.isNotEmpty
            ? reviewDraft.instagramHandle
            : next.instagramHandle,
      );
      syncedReview = true;
    } catch (_) {
      // Continue safely if Review Studio provider hasn't resolved yet.
    }

    try {
      final lb = ref.read(liveBrewMirrorProvider);
      if (lb.seats.isNotEmpty || lb.branding != null) {
        final mappedLocal = lb.seats
            .map(
              (s) => TableQrSeatItem(
                seatLabel: s.seatLabel,
                seatSlug: s.seatSlug,
                zoneArea: s.zoneArea,
              ),
            )
            .toList();
        final resolvedLbName = _pickPreferredCafeName(
          candidate: lb.branding?.cafeDisplayName ?? '',
          current: next.cafeDisplayName,
        );
        final lbSlug = lb.branding?.cafeSlug.trim() ?? '';
        next = next.copyWith(
          cafeDisplayName: resolvedLbName,
          cafeSlug: (lbSlug.isNotEmpty &&
                  !lbSlug.toLowerCase().contains('bisnis123') &&
                  resolvedLbName == lb.branding?.cafeDisplayName.trim())
              ? sanitizeTableSlug(lbSlug)
              : sanitizeTableSlug(resolvedLbName),
          seats: mappedLocal.isNotEmpty ? mappedLocal : next.seats,
          selectedSeatIndex: 0,
        );
        syncedWorkspace = true;
      }
    } catch (_) {}

    final isFlutterTest =
        !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (!isFlutterTest) {
      String storeName = '';
      String storeExplicitSlug = '';
      try {
        final storeCfg = await BusinessPosApiService.fetchStoreConfig();
        storeName = storeCfg?.storeName.trim() ?? '';
        storeExplicitSlug = storeCfg?.cafeSlug.trim() ?? '';
      } catch (_) {}
      try {
        final ws = await ref.read(liveBrewV2ApiProvider).getBusinessWorkspace();
        if (_disposed) return;
        final mappedSeats = ws.seats
            .map(
              (s) => TableQrSeatItem(
                seatLabel: s.seatLabel,
                seatSlug: s.seatSlug,
                zoneArea: s.zoneArea,
              ),
            )
            .toList();
        final resolvedWsName = _pickPreferredCafeName(
          candidate: ws.branding.cafeDisplayName,
          current: next.cafeDisplayName,
          storeName: storeName,
        );
        final wsSlug = ws.branding.cafeSlug.trim();
        final hasExplicitStoreSlug = storeExplicitSlug.length >= 2 &&
            !_isPlaceholderCafeName(storeExplicitSlug);
        next = next.copyWith(
          cafeDisplayName: resolvedWsName,
          cafeSlug: hasExplicitStoreSlug
              ? sanitizeTableSlug(storeExplicitSlug)
              : ((wsSlug.isNotEmpty &&
                      !wsSlug.toLowerCase().contains('bisnis123') &&
                      resolvedWsName == ws.branding.cafeDisplayName.trim())
                  ? sanitizeTableSlug(wsSlug)
                  : sanitizeTableSlug(resolvedWsName)),
          seats: mappedSeats.isNotEmpty ? mappedSeats : next.seats,
          selectedSeatIndex: 0,
        );
        syncedWorkspace = true;
      } catch (_) {
        if (storeName.isNotEmpty && !_isPlaceholderCafeName(storeName)) {
          final hasExplicitStoreSlug = storeExplicitSlug.length >= 2 &&
              !_isPlaceholderCafeName(storeExplicitSlug);
          next = next.copyWith(
            cafeDisplayName: storeName,
            cafeSlug: hasExplicitStoreSlug
                ? sanitizeTableSlug(storeExplicitSlug)
                : sanitizeTableSlug(storeName),
          );
        }
      }
    }

    if (_disposed) return;
    final msg = silent
        ? state.statusMessage
        : (syncedWorkspace
            ? 'Sinkronisasi berhasil: branding, ${next.seats.length} meja Live Brew/Waiter Call & link Google Review!'
            : syncedReview
                ? 'Data branding & link Google Review disinkronkan (gunakan daftar meja lokal).'
                : 'Sinkronisasi lokal selesai.');

    state = state.copyWith(
      config: next,
      isSyncing: false,
      statusMessage: msg,
    );
    await _saveToPrefs(next);
  }
}
