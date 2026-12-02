import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../beans_radar/data/beans_radar_repository.dart';
import '../../../beans_radar/presentation/controllers/radar_gps_controller.dart';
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
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        lastNotice: e is DioException && e.response?.statusCode == 401
            ? 'Sesi login Anda telah berakhir. Silakan logout lalu login ulang di menu Profil.'
            : null,
      );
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
      BeansRadarRepository.invalidateCache();
      if (!_isTestEnv) {
        unawaited(
          ref.read(beansRadarGpsProvider.notifier).invalidateAndReload(),
        );
      }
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
        lastNotice: _formatRadarError(
          e,
          fallback: 'Gagal menyimpan konfigurasi radar. Silakan coba lagi.',
        ),
      );
      return false;
    }
  }

  Future<void> toggleActive(bool active) async {
    final prevActive = state.isPriorityActive;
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
      BeansRadarRepository.invalidateCache();
      if (!_isTestEnv) {
        unawaited(
          ref.read(beansRadarGpsProvider.notifier).invalidateAndReload(),
        );
      }
      state = state.copyWith(
        isPriorityActive: dash.isPriorityActive,
        listing: dash.listing,
        lastNotice: active
            ? 'Prioritas Radar diaktifkan kembali.'
            : 'Prioritas Radar dijeda sementara.',
      );
    } catch (e) {
      state = state.copyWith(
        isPriorityActive: prevActive,
        lastNotice: _formatRadarError(
          e,
          fallback: 'Gagal memperbarui status Prioritas Radar.',
        ),
      );
    }
  }

  @visibleForTesting
  String formatRadarErrorForTest(Object e, {required String fallback}) =>
      _formatRadarError(e, fallback: fallback);

  String _formatRadarError(Object e, {required String fallback}) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      final raw = e.response?.data;
      final serverMsg =
          (raw is Map ? raw['message'] : null)?.toString().trim();
      if (code == 401) {
        return 'Sesi login Anda telah berakhir. Silakan logout lalu login ulang di menu Profil, kemudian simpan kembali.';
      }
      if (code == 403) {
        return (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : 'Fitur Prioritas Radar khusus untuk akun Business atau Admin.';
      }
      if (code == 400 || code == 422) {
        return (serverMsg != null && serverMsg.isNotEmpty)
            ? serverMsg
            : fallback;
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        return 'Koneksi ke server sedang sibuk. Silakan coba simpan beberapa saat lagi.';
      }
    }
    return fallback;
  }

  void clearNotice() {
    state = state.copyWith(clearNotice: true);
  }
}
