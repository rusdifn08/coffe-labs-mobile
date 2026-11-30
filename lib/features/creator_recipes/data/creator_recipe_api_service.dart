import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../domain/creator_recipe_models.dart';

final creatorRecipeApiServiceProvider =
    Provider<CreatorRecipeApiService>((ref) {
  return CreatorRecipeApiService(ref.watch(dioClientProvider));
});

class CreatorRecipeApiService {
  final Dio _dio;
  CreatorRecipeApiService(this._dio);

  Future<CreatorWorldRecipeModel> publishRecipe(
    CreatorPublishDraft draft,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/creator-recipes/publish',
      data: draft.toPublishJson(),
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return CreatorWorldRecipeModel.fromJson(data);
  }

  Future<({List<CreatorWorldRecipeModel> recipes, int totalBrews, int totalExp})>
      listMyRecipes() async {
    final res =
        await _dio.get<Map<String, dynamic>>('/api/v1/creator-recipes/mine');
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final list = (data['recipes'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => CreatorWorldRecipeModel.fromJson(e.cast<String, dynamic>()))
        .toList();
    return (
      recipes: list,
      totalBrews: ((data['total_verified_brews'] as num?) ?? 0).toInt(),
      totalExp: ((data['total_creator_exp'] as num?) ?? 0).toInt(),
    );
  }

  Future<List<CreatorWorldRecipeModel>> listWorldRecipes({
    String source = 'ALL',
    String? methodId,
    String? search,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/world-recipes',
      queryParameters: {
        'source': source,
        if (methodId != null && methodId.isNotEmpty) 'method_id': methodId,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final list = (res.data?['data'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => CreatorWorldRecipeModel.fromJson(e.cast<String, dynamic>()))
        .toList();
    return list;
  }

  Future<void> archiveRecipe(String id) async {
    await _dio.delete<Map<String, dynamic>>('/api/v1/creator-recipes/$id');
  }
}
