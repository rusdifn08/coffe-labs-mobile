import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../seller_store/domain/seller_store_models.dart';
import '../../data/business_radar_api_service.dart';
import '../../domain/business_radar_models.dart';

class BusinessRadarState {
  final bool isLoading;
  final bool isSaving;
  final bool previewOnly;
  final bool hasListing;
  final bool isPriorityActive;
  final BusinessRadarListing? listing;
  final BusinessRadarRoiSummary roi;
  final List<BusinessRadarFeaturedMenu> suggestedMenus;
  final List<NearbyClaimCandidate> nearbyClaimCandidates;
  final String? lastNotice;

  const BusinessRadarState({
    this.isLoading = false,
    this.isSaving = false,
    this.previewOnly = false,
    this.hasListing = false,
    this.isPriorityActive = false,
    this.listing,
    this.roi = const BusinessRadarRoiSummary(),
    this.suggestedMenus = const [],
    this.nearbyClaimCandidates = const [],
    this.lastNotice,
  });

  BusinessRadarState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? previewOnly,
    bool? hasListing,
    bool? isPriorityActive,
    BusinessRadarListing? listing,
    BusinessRadarRoiSummary? roi,
    List<BusinessRadarFeaturedMenu>? suggestedMenus,
    List<NearbyClaimCandidate>? nearbyClaimCandidates,
    String? lastNotice,
    bool clearNotice = false,
  }) {
    return BusinessRadarState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      previewOnly: previewOnly ?? this.previewOnly,
      hasListing: hasListing ?? this.hasListing,
      isPriorityActive: isPriorityActive ?? this.isPriorityActive,
      listing: listing ?? this.listing,
      roi: roi ?? this.roi,
      suggestedMenus: suggestedMenus ?? this.suggestedMenus,
      nearbyClaimCandidates:
          nearbyClaimCandidates ?? this.nearbyClaimCandidates,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
    );
  }
}

final businessRadarControllerProvider =
    NotifierProvider<BusinessRadarNotifier, BusinessRadarState>(
  BusinessRadarNotifier.new,
);

class BusinessRadarNotifier extends Notifier<BusinessRadarState> {
  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  BusinessRadarState build() => const BusinessRadarState();

  Future<void> initialize({bool previewOnly = false}) async {
    state = state.copyWith(previewOnly: previewOnly);
    if (previewOnly || _isTestEnv) {
      if (state.suggestedMenus.isEmpty) {
        state = state.copyWith(
          suggestedMenus: const [
            BusinessRadarFeaturedMenu(
              name: 'V60 Malabar Natural',
              category: 'Manual Brew',
              priceIdr: 38000,
              isBestSeller: true,
            ),
            BusinessRadarFeaturedMenu(
              name: 'Iced Oat Latte',
              category: 'Signature Espresso',
              priceIdr: 32000,
              isBestSeller: true,
            ),
          ],
        );
      }
      return;
    }
    await load();
  }

  Future<void> load() async {
    if (state.previewOnly || _isTestEnv) return;
    state = state.copyWith(isLoading: true);
    try {
      final dash =
          await ref.read(businessRadarApiServiceProvider).getMyListing();
      state = state.copyWith(
        isLoading: false,
        hasListing: dash.hasListing,
        isPriorityActive: dash.isPriorityActive,
        listing: dash.listing,
        roi: dash.roi,
        suggestedMenus: dash.suggestedMenus,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> checkNearbyClaim({
    required double latitude,
    required double longitude,
    required String name,
  }) async {
    if (state.previewOnly || _isTestEnv) return;
    try {
      final list = await ref
          .read(businessRadarApiServiceProvider)
          .checkNearbyClaim(latitude: latitude, longitude: longitude, name: name);
      state = state.copyWith(nearbyClaimCandidates: list);
    } catch (_) {}
  }

  Future<CompressedMediaResult?> uploadIfLive(
    CompressedMediaResult? media,
    SellerAssetBudget budget,
  ) async {
    if (media == null) return null;
    if (state.previewOnly || _isTestEnv) return media;
    try {
      return await ref
          .read(businessRadarApiServiceProvider)
          .uploadCompressedAsset(media, budget);
    } catch (_) {
      return media;
    }
  }

  Future<bool> saveListing(BusinessRadarListing next) async {
    state = state.copyWith(isSaving: true);
    if (state.previewOnly || _isTestEnv) {
      state = state.copyWith(
        isSaving: false,
        hasListing: true,
        isPriorityActive: next.isBusinessPriority,
        listing: next,
        lastNotice:
            'Prioritas Radar aktif (${next.priorityBoostRadiusKm.toStringAsFixed(0)} km)!',
      );
      return true;
    }
    try {
      final dash = await ref
          .read(businessRadarApiServiceProvider)
          .upsertListing(next);
      state = state.copyWith(
        isSaving: false,
        hasListing: dash.hasListing,
        isPriorityActive: dash.isPriorityActive,
        listing: dash.listing ?? next,
        roi: dash.roi,
        lastNotice:
            'Profil Prioritas Radar aktif & disinkronkan secara real-time!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        lastNotice: 'Gagal menyimpan konfigurasi radar: $e',
      );
      return false;
    }
  }

  Future<void> toggleActive(bool active) async {
    state = state.copyWith(isPriorityActive: active);
    if (state.previewOnly || _isTestEnv || !state.hasListing) {
      if (state.listing != null) {
        state = state.copyWith(
          listing: state.listing!.copyWith(isBusinessPriority: active),
        );
      }
      return;
    }
    try {
      final dash =
          await ref.read(businessRadarApiServiceProvider).toggleActive(active);
      state = state.copyWith(
        isPriorityActive: dash.isPriorityActive,
        listing: dash.listing,
        lastNotice: active
            ? 'Prioritas Radar diaktifkan kembali.'
            : 'Prioritas Radar dijeda sementara.',
      );
    } catch (_) {}
  }

  void clearNotice() {
    state = state.copyWith(clearNotice: true);
  }
}
