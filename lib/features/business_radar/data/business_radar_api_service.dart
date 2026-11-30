import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../seller_store/domain/seller_store_models.dart';
import '../domain/business_radar_models.dart';

final businessRadarApiServiceProvider = Provider<BusinessRadarApiService>((ref) {
  return BusinessRadarApiService(ref.watch(dioClientProvider));
});

class BusinessRadarApiService {
  final Dio _dio;
  BusinessRadarApiService(this._dio);

  Future<BusinessRadarDashboardPayload> getMyListing() async {
    final res = await _dio
        .get<Map<String, dynamic>>('/api/v1/business-radar/my-listing');
    return _parseDashboard(
      (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }

  Future<BusinessRadarDashboardPayload> upsertListing(
    BusinessRadarListing listing,
  ) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/business-radar/my-listing',
      data: listing.toUpsertJson(),
    );
    return _parseDashboard(
      (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }

  Future<BusinessRadarDashboardPayload> toggleActive(bool active) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/v1/business-radar/my-listing/toggle',
      data: {'is_business_priority': active},
    );
    return _parseDashboard(
      (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }

  Future<List<NearbyClaimCandidate>> checkNearbyClaim({
    required double latitude,
    required double longitude,
    required String name,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/business-radar/check-nearby-claim',
      data: {'latitude': latitude, 'longitude': longitude, 'name': name},
    );
    final raw = res.data?['data'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => NearbyClaimCandidate.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<CompressedMediaResult> uploadCompressedAsset(
    CompressedMediaResult media,
    SellerAssetBudget budget,
  ) async {
    final assetKind = budget == SellerAssetBudget.storeLogo ? 'logo' : 'gallery';
    final signRes = await _dio.post<Map<String, dynamic>>(
      '/api/v1/business-radar/media/sign',
      data: {
        'asset_kind': assetKind,
        'size_bytes': media.compressedSizeBytes,
      },
    );
    final sig =
        (signRes.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final uploadUrl = (sig['upload_url'] ?? '').toString();
    final formData = FormData.fromMap({
      'api_key': (sig['api_key'] ?? '').toString(),
      'timestamp': (sig['timestamp'] ?? '').toString(),
      'signature': (sig['signature'] ?? '').toString(),
      'folder': (sig['folder'] ?? '').toString(),
      'file': MultipartFile.fromBytes(
        media.webpBytes,
        filename: 'radar_${assetKind}.webp',
      ),
    });

    final cloudDio = Dio();
    final upRes = await cloudDio.post<Map<String, dynamic>>(
      uploadUrl,
      data: formData,
    );
    final url =
        (upRes.data?['secure_url'] ?? upRes.data?['url'] ?? '').toString();
    final pid = upRes.data?['public_id']?.toString();
    return media.withUploaded(url, pid);
  }

  BusinessRadarDashboardPayload _parseDashboard(Map<String, dynamic> data) {
    final hasListing = data['has_listing'] == true && data['listing'] is Map;
    final roi = BusinessRadarRoiSummary.fromJson(
      (data['roi'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final rawSuggested = data['suggested_menus'] as List? ?? const [];
    final suggested = rawSuggested
        .whereType<Map>()
        .map((e) => BusinessRadarFeaturedMenu.fromJson(e.cast<String, dynamic>()))
        .toList();

    return BusinessRadarDashboardPayload(
      hasListing: hasListing,
      isPriorityActive: data['is_priority_active'] == true,
      listing:
          hasListing ? BusinessRadarListing.fromDetailResponse(data) : null,
      roi: roi,
      suggestedMenus: suggested,
    );
  }
}
