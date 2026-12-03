import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../../beans_radar/models/beans_radar_models.dart';
import '../../data/services/review_studio_api_service.dart';
import '../../domain/review_studio_models.dart';

@immutable
class ReviewStudioState {
  final ReviewStudioCardConfig draft;
  final ReviewCardSide activeSide;
  final ResolvedGooglePlace? lastResolvedPlace;
  final List<ReviewStudioCardConfig> savedCards;
  final ReviewCardScanAnalytics? activeAnalytics;
  final bool isResolving;
  final bool isSaving;
  final bool isLoadingSaved;
  final String? errorMessage;
  final String? statusMessage;

  const ReviewStudioState({
    required this.draft,
    this.activeSide = ReviewCardSide.front,
    this.lastResolvedPlace,
    this.savedCards = const [],
    this.activeAnalytics,
    this.isResolving = false,
    this.isSaving = false,
    this.isLoadingSaved = false,
    this.errorMessage,
    this.statusMessage,
  });

  ReviewStudioState copyWith({
    ReviewStudioCardConfig? draft,
    ReviewCardSide? activeSide,
    ResolvedGooglePlace? lastResolvedPlace,
    bool clearResolvedPlace = false,
    List<ReviewStudioCardConfig>? savedCards,
    ReviewCardScanAnalytics? activeAnalytics,
    bool clearAnalytics = false,
    bool? isResolving,
    bool? isSaving,
    bool? isLoadingSaved,
    String? errorMessage,
    bool clearError = false,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return ReviewStudioState(
      draft: draft ?? this.draft,
      activeSide: activeSide ?? this.activeSide,
      lastResolvedPlace: clearResolvedPlace
          ? null
          : (lastResolvedPlace ?? this.lastResolvedPlace),
      savedCards: savedCards ?? this.savedCards,
      activeAnalytics:
          clearAnalytics ? null : (activeAnalytics ?? this.activeAnalytics),
      isResolving: isResolving ?? this.isResolving,
      isSaving: isSaving ?? this.isSaving,
      isLoadingSaved: isLoadingSaved ?? this.isLoadingSaved,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class ReviewStudioController extends Notifier<ReviewStudioState> {
  bool _disposed = false;
  bool _syncingUnified = false;

  ReviewStudioApiService get _api => ref.read(reviewStudioApiProvider);

  @override
  ReviewStudioState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    ref.listen<UnifiedQrPrintConfig>(unifiedQrPrintProvider, (prev, next) {
      if (_disposed || _syncingUnified) return;
      applyUnifiedPrintConfig(next);
    });
    final unified = ref.read(unifiedQrPrintProvider);
    final initialDraft = ReviewStudioCardConfig.defaults().copyWith(
      sizePreset: _matchReviewPreset(unified.widthMm, unified.heightMm),
      widthMm: unified.widthMm.clamp(35.0, 420.0),
      heightMm: unified.heightMm.clamp(35.0, 594.0),
      includeBleedCropMarks: unified.includeBleedAndCropMarks,
    );
    Future.microtask(loadSavedCards);
    return ReviewStudioState(draft: initialDraft);
  }

  void _pushUnifiedSync(ReviewStudioCardConfig draft) {
    _syncingUnified = true;
    try {
      ref.read(unifiedQrPrintProvider.notifier).syncFromExternal(
            widthMm: draft.widthMm,
            heightMm: draft.heightMm,
            includeBleedAndCropMarks: draft.includeBleedCropMarks,
          );
    } finally {
      _syncingUnified = false;
    }
  }

  static ReviewSizePreset _matchReviewPreset(double wMm, double hMm) {
    for (final p in ReviewSizePreset.values) {
      if (p == ReviewSizePreset.custom) continue;
      if ((p.widthMm - wMm).abs() < 0.6 && (p.heightMm - hMm).abs() < 0.6) {
        return p;
      }
    }
    return ReviewSizePreset.custom;
  }

  void applyUnifiedPrintConfig(UnifiedQrPrintConfig unified) {
    final preset = _matchReviewPreset(unified.widthMm, unified.heightMm);
    final nextDraft = state.draft.copyWith(
      sizePreset: preset,
      widthMm: unified.widthMm.clamp(35.0, 420.0),
      heightMm: unified.heightMm.clamp(35.0, 594.0),
      includeBleedCropMarks: unified.includeBleedAndCropMarks,
    );
    if ((nextDraft.widthMm - state.draft.widthMm).abs() < 0.05 &&
        (nextDraft.heightMm - state.draft.heightMm).abs() < 0.05 &&
        nextDraft.includeBleedCropMarks == state.draft.includeBleedCropMarks &&
        nextDraft.sizePreset == state.draft.sizePreset) {
      return;
    }
    state = state.copyWith(draft: nextDraft);
  }

  Future<void> loadSavedCards() async {
    if (_disposed) return;
    state = state.copyWith(isLoadingSaved: true, clearError: true);
    final cards = await _api.listCards();
    if (_disposed) return;
    state = state.copyWith(savedCards: cards, isLoadingSaved: false);
  }

  void updateDraft(ReviewStudioCardConfig next) {
    state = state.copyWith(draft: next, clearError: true, clearStatus: true);
    _pushUnifiedSync(next);
  }

  void syncStoreName(String name) {
    final clean = name.trim();
    if (clean.length < 2) return;
    if (state.draft.cafeDisplayName.trim() == clean) return;
    state = state.copyWith(
      draft: state.draft.copyWith(cafeDisplayName: clean),
    );
  }

  void selectTemplate(ReviewCardTemplateKind template) {
    var next = state.draft.copyWith(templateKind: template);
    if (template == ReviewCardTemplateKind.minimalistNfcCard) {
      next = next.copyWith(
        sizePreset: ReviewSizePreset.cardCr80,
        widthMm: ReviewSizePreset.cardCr80.widthMm,
        heightMm: ReviewSizePreset.cardCr80.heightMm,
      );
    } else if (next.sizePreset == ReviewSizePreset.cardCr80) {
      next = next.copyWith(
        sizePreset: ReviewSizePreset.standeeA6,
        widthMm: ReviewSizePreset.standeeA6.widthMm,
        heightMm: ReviewSizePreset.standeeA6.heightMm,
      );
    }
    state = state.copyWith(
      draft: next,
      activeSide: ReviewCardSide.front,
      clearError: true,
    );
    _pushUnifiedSync(next);
  }

  void selectSizePreset(ReviewSizePreset preset) {
    if (preset == ReviewSizePreset.custom) {
      state = state.copyWith(
        draft: state.draft.copyWith(sizePreset: ReviewSizePreset.custom),
      );
      return;
    }
    final next = state.draft.copyWith(
      sizePreset: preset,
      widthMm: preset.widthMm,
      heightMm: preset.heightMm,
    );
    state = state.copyWith(draft: next);
    _pushUnifiedSync(next);
  }

  void setCustomSizeMm({required double widthMm, required double heightMm}) {
    final next = state.draft.copyWith(
      sizePreset: ReviewSizePreset.custom,
      widthMm: widthMm.clamp(35.0, 420.0),
      heightMm: heightMm.clamp(35.0, 594.0),
    );
    state = state.copyWith(draft: next);
    _pushUnifiedSync(next);
  }

  void swapOrientation() {
    final swappedW = state.draft.heightMm;
    final swappedH = state.draft.widthMm;
    final next = state.draft.copyWith(
      sizePreset: _matchReviewPreset(swappedW, swappedH),
      widthMm: swappedW.clamp(35.0, 420.0),
      heightMm: swappedH.clamp(35.0, 594.0),
    );
    state = state.copyWith(draft: next);
    _pushUnifiedSync(next);
  }

  void setBleedAndCropMarks(bool enabled) {
    final next = state.draft.copyWith(includeBleedCropMarks: enabled);
    state = state.copyWith(draft: next);
    _pushUnifiedSync(next);
  }

  void toggleCardSide() {
    state = state.copyWith(
      activeSide: state.activeSide == ReviewCardSide.front
          ? ReviewCardSide.back
          : ReviewCardSide.front,
    );
  }

  void applyLanguage(String langCode) {
    final isEn = langCode == 'en';
    state = state.copyWith(
      draft: state.draft.copyWith(
        languageCode: langCode,
        headlineText: isEn ? 'Help Us With A' : 'Bantu Kami Dengan',
        subtitleText: isEn
            ? 'Point your phone camera at QR to write a review'
            : 'Arahkan kamera HP Anda ke kode QR untuk ulasan',
        ctaScanText: isEn ? 'SCAN QR CODE' : 'SCAN QR',
      ),
    );
  }

  Future<bool> resolveMapsUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Tempel tautan Google Maps kafe Anda terlebih dahulu.',
      );
      return false;
    }

    state = state.copyWith(
      isResolving: true,
      clearError: true,
      clearStatus: true,
    );

    final fastLocal = ReviewStudioCardConfig.tryExtractDirectLocally(trimmed);
    if (fastLocal != null) {
      final updated = state.draft.copyWith(
        originalMapsUrl: trimmed,
        resolvedPlaceId: fastLocal.placeId,
        directReviewUrl: fastLocal.directReviewUrl,
      );
      state = state.copyWith(
        draft: updated,
        lastResolvedPlace: fastLocal,
        isResolving: false,
        statusMessage: 'Direct Google Review Link siap!',
      );
      return true;
    }

    try {
      final resolved = await _api.resolveMapsLink(
        trimmed,
        placeNameHint: state.draft.cafeDisplayName,
      );
      if (_disposed) return false;

      final nextName = resolved.cafeName.trim().isNotEmpty &&
              resolved.cafeName != 'Coffee Shop Anda'
          ? resolved.cafeName
          : state.draft.cafeDisplayName;

      state = state.copyWith(
        draft: state.draft.copyWith(
          cafeDisplayName: nextName,
          originalMapsUrl: trimmed,
          resolvedPlaceId: resolved.placeId,
          resolvedCid: resolved.cid,
          directReviewUrl: resolved.directReviewUrl,
          initialGoogleRating: resolved.rating,
          initialReviewsCount: resolved.reviewsCount,
        ),
        lastResolvedPlace: resolved,
        isResolving: false,
        statusMessage: resolved.confidence == 'cid_fallback'
            ? 'Link dikonversi via Google CID (tambahkan Places API Key untuk Place ID ChIJ langsung).'
            : 'Target langsung ke Form Ulasan Google (${resolved.placeId}) terverifikasi!',
      );
      return true;
    } catch (e) {
      if (_disposed) return false;
      state = state.copyWith(
        isResolving: false,
        errorMessage: 'Gagal mengonversi link Google Maps: $e',
      );
      return false;
    }
  }

  Future<void> applyRadarPlace(RadarPlaceCard place) async {
    final mapsUrl = (place.googleMapsUrl ?? '').trim();

    if (mapsUrl.startsWith('https://')) {
      final quickLocal = ReviewStudioCardConfig.tryExtractDirectLocally(mapsUrl);
      if (quickLocal != null) {
        state = state.copyWith(
          draft: state.draft.copyWith(
            cafeDisplayName: place.name,
            originalMapsUrl: mapsUrl,
            resolvedPlaceId: quickLocal.placeId,
            directReviewUrl: quickLocal.directReviewUrl,
            initialGoogleRating: place.rating,
            initialReviewsCount: place.reviewsCount,
          ),
          lastResolvedPlace: ResolvedGooglePlace(
            cafeName: place.name,
            placeId: quickLocal.placeId,
            directReviewUrl: quickLocal.directReviewUrl,
            canonicalMapsUrl: mapsUrl,
            latitude: place.latitude,
            longitude: place.longitude,
            rating: place.rating,
            reviewsCount: place.reviewsCount,
            confidence: quickLocal.confidence,
            sourceTier: 'beans_radar',
          ),
          statusMessage: 'Dipilih dari Beans Radar: ${place.name}',
          clearError: true,
        );
        return;
      }

      state = state.copyWith(
        draft: state.draft.copyWith(
          cafeDisplayName: place.name,
          initialGoogleRating: place.rating,
          initialReviewsCount: place.reviewsCount,
        ),
      );
      await resolveMapsUrl(mapsUrl);
      return;
    }

    final fallbackMapsQuery = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${place.name} ${place.cityKabupaten}'.trim(),
    }).toString();

    state = state.copyWith(
      draft: state.draft.copyWith(
        cafeDisplayName: place.name,
        originalMapsUrl: fallbackMapsQuery,
        initialGoogleRating: place.rating,
        initialReviewsCount: place.reviewsCount,
      ),
    );
    await resolveMapsUrl(fallbackMapsQuery);
  }

  Future<bool> saveCurrentCard() async {
    if (state.isSaving) return false;
    state = state.copyWith(isSaving: true, clearError: true, clearStatus: true);
    try {
      final saved = await _api.saveCard(state.draft);
      if (_disposed) return false;
      final list = List<ReviewStudioCardConfig>.from(state.savedCards);
      final idx = list.indexWhere((c) => c.id != null && c.id == saved.id);
      if (idx >= 0) {
        list[idx] = saved;
      } else {
        list.insert(0, saved);
      }
      await _api.saveLocalCards(list);
      state = state.copyWith(
        draft: saved,
        savedCards: list,
        isSaving: false,
        statusMessage: 'Desain stiker QR berhasil disimpan!',
      );
      return true;
    } catch (e) {
      if (_disposed) return false;
      // Local fallback save so work is never lost offline
      final localSaved = state.draft.copyWith(
        id: state.draft.id ?? 'local_${DateTime.now().millisecondsSinceEpoch}',
      );
      final list = [
        localSaved,
        ...state.savedCards.where((c) => c.id != localSaved.id),
      ];
      await _api.saveLocalCards(list);
      state = state.copyWith(
        draft: localSaved,
        savedCards: list,
        isSaving: false,
        statusMessage:
            'Tersimpan lokal di perangkat (sinkronkan cloud saat online & berlisensi Business).',
      );
      return true;
    }
  }

  void loadCardIntoEditor(ReviewStudioCardConfig card) {
    state = state.copyWith(
      draft: card,
      activeSide: ReviewCardSide.front,
      clearError: true,
      statusMessage: 'Desain "${card.cafeDisplayName}" dimuat ke studio.',
    );
  }

  Future<void> deleteSavedCard(ReviewStudioCardConfig card) async {
    final cardId = card.id;
    if (cardId != null && !cardId.startsWith('local_')) {
      try {
        await _api.deleteCard(cardId);
      } catch (_) {}
    }
    final list = state.savedCards.where((c) => c.id != cardId).toList();
    await _api.saveLocalCards(list);
    if (!_disposed) {
      state = state.copyWith(savedCards: list);
    }
  }

  Future<void> refreshAnalytics(String cardId) async {
    if (cardId.startsWith('local_')) return;
    try {
      final stats = await _api.fetchAnalytics(cardId);
      if (!_disposed && stats != null) {
        state = state.copyWith(activeAnalytics: stats);
      }
    } catch (_) {}
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearStatus: true);
  }
}

final reviewStudioProvider =
    NotifierProvider<ReviewStudioController, ReviewStudioState>(
  ReviewStudioController.new,
);
