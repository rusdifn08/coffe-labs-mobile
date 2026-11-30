import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../seller_store/domain/seller_store_models.dart';
import '../domain/pro_studio_models.dart';

final proStudioApiServiceProvider = Provider<ProStudioApiService>((ref) {
  return ProStudioApiService(ref.watch(dioClientProvider));
});

class ProStudioApiService {
  final Dio _dio;
  ProStudioApiService(this._dio);

  Future<ProIdentitySettings> getMyIdentity() async {
    final res =
        await _dio.get<Map<String, dynamic>>('/api/v1/pro-studio/identity');
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ProIdentitySettings.fromJson(data);
  }

  Future<ProIdentitySettings> updateMyIdentity(
    ProIdentitySettings identity,
  ) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/pro-studio/identity',
      data: identity.toUpsertJson(),
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ProIdentitySettings.fromJson(data);
  }

  Future<List<GrinderCatalogItem>> listGrinders() async {
    final res =
        await _dio.get<Map<String, dynamic>>('/api/v1/pro-studio/grinders');
    final list = (res.data?['data'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => GrinderCatalogItem.fromJson(e.cast<String, dynamic>()))
        .toList();
    return list;
  }

  Future<ProBaristaLabSettings> getBaristaLab() async {
    final res =
        await _dio.get<Map<String, dynamic>>('/api/v1/pro-studio/barista-lab');
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ProBaristaLabSettings.fromJson(data);
  }

  Future<ProBaristaLabSettings> updateBaristaLab(
    ProBaristaLabSettings settings,
  ) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/pro-studio/barista-lab',
      data: settings.toJson(),
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return ProBaristaLabSettings.fromJson(data);
  }

  Future<CompressedMediaResult> uploadCompressedAsset(
    CompressedMediaResult media,
    SellerAssetBudget budget,
  ) async {
    final signRes = await _dio.post<Map<String, dynamic>>(
      '/api/v1/pro-studio/media/sign',
      data: {
        'asset_kind': budget.apiKind,
        'size_bytes': media.compressedSizeBytes,
      },
    );
    final sig =
        (signRes.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final uploadUrl = (sig['upload_url'] ?? '').toString();
    if (uploadUrl.isEmpty) return media;

    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        media.webpBytes,
        filename: '${budget.apiKind}.webp',
      ),
      'api_key': sig['api_key'],
      'timestamp': sig['timestamp'],
      'signature': sig['signature'],
      'folder': sig['folder'],
    });
    final upRes = await Dio().post<Map<String, dynamic>>(uploadUrl, data: form);
    final upData = upRes.data ?? const {};
    return media.withUploaded(
      (upData['secure_url'] ?? '').toString(),
      upData['public_id']?.toString(),
    );
  }
}
