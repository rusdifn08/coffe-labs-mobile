import 'dart:collection';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/assets/cloud_dataset_service.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/rust_api_client.dart';
import '../../../data/roastery_catalog.dart';
import '../domain/models/radar_filter_state.dart';
import '../models/beans_radar_models.dart';

/// Top-level Isolate parser untuk dataset offline 10K tempat agar UI tidak jank.
Map<String, dynamic> _decodeBundledPlacesJson(String raw) {
  final parsed = jsonDecode(raw);
  if (parsed is Map<String, dynamic>) {
    final total = ((parsed['total_neondb'] as num?) ?? 10000).toInt();
    final items = (parsed['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    return {'total': total, 'items': items};
  }
  return {'total': 10000, 'items': const <Map<String, dynamic>>[]};
}

class _CachedRadarEntry {
  final RadarNearbyResult result;
  final DateTime expiresAt;
  const _CachedRadarEntry(this.result, this.expiresAt);
}

class BeansRadarRepository {
  static const Duration _primaryTimeout = Duration(seconds: 10);
  static const Duration _fallbackTimeout = Duration(seconds: 6);
  static const Duration _cacheTtl = Duration(seconds: 45);
  static const int _maxCacheEntries = 32;

  static final LinkedHashMap<String, _CachedRadarEntry> _memoryCache =
      LinkedHashMap<String, _CachedRadarEntry>();

  final RustApiClient? _api;
  List<Map<String, dynamic>>? _bundledPlacesCache;
  int _bundledTotalIndexed = 10000;

  BeansRadarRepository({RustApiClient? api}) : _api = api;

  /// Invalidate seluruh cache query lokal (dipanggil saat Pengaturan Radar disimpan/di-toggle).
  static void invalidateCache() => _memoryCache.clear();

  static String _buildCacheKey({
    required double lat,
    required double lng,
    required double radiusKm,
    required RadarAppMode radarMode,
    required StrictRadarCategory strictCategory,
    required bool openNowOnly,
    required double minRating,
    required bool sellsBeansOnly,
    required RadarSortMode sort,
    required String search,
    required int limit,
  }) {
    // Kuantisasi ~220m (0.002°) agar pergerakan GPS mikro tetap cache-hit instan (<1ms).
    final qLat = (lat * 500).round();
    final qLng = (lng * 500).round();
    return '$qLat:$qLng:${radiusKm.toStringAsFixed(1)}:${radarMode.apiValue}:'
        '${strictCategory.apiValue}:$openNowOnly:${minRating.toStringAsFixed(1)}:'
        '$sellsBeansOnly:${sort.apiValue}:${search.trim().toLowerCase()}:$limit';
  }

  static RadarNearbyResult? _getCached(String key) {
    final entry = _memoryCache[key];
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) {
      _memoryCache.remove(key);
      return null;
    }
    // Promote LRU
    _memoryCache.remove(key);
    _memoryCache[key] = entry;
    return entry.result;
  }

  static void _putCached(String key, RadarNearbyResult result) {
    if (result.isOfflineFallback) return;
    _memoryCache.remove(key);
    if (_memoryCache.length >= _maxCacheEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
    _memoryCache[key] =
        _CachedRadarEntry(result, DateTime.now().add(_cacheTtl));
  }

  Future<List<Map<String, dynamic>>> _loadBundledPlaces() async {
    if (_bundledPlacesCache != null) return _bundledPlacesCache!;
    try {
      final raw = await CloudDatasetService.loadDatasetString(
        'indonesia_radar_top_places',
      );
      if (raw == null || raw.isEmpty) {
        _bundledPlacesCache = const [];
        return _bundledPlacesCache!;
      }
      final decoded = kIsWeb
          ? _decodeBundledPlacesJson(raw)
          : await compute(_decodeBundledPlacesJson, raw);
      _bundledTotalIndexed = (decoded['total'] as int?) ?? 10000;
      final list = (decoded['items'] as List<Map<String, dynamic>>?) ?? const [];
      _bundledPlacesCache = list;
      return list;
    } catch (_) {}
    _bundledPlacesCache = const [];
    return _bundledPlacesCache!;
  }

  /// Wrapper strict filter yang kompatibel dengan mock/subclass override `fetchNearby`.
  Future<RadarNearbyResult> fetchNearbyStrict({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
    RadarAppMode radarMode = RadarAppMode.all,
    StrictRadarCategory strictCategory = StrictRadarCategory.all,
    bool openNowOnly = false,
    double minRating = 0.0,
    bool sellsBeansOnly = false,
    RadarSortMode sort = RadarSortMode.nearest,
    String search = '',
    int limit = 80,
    bool forceRefresh = false,
  }) async {
    if (runtimeType == BeansRadarRepository) {
      return _fetchNearbyInternal(
        lat: lat,
        lng: lng,
        radiusKm: radiusKm,
        radarMode: radarMode,
        category: strictCategory.toLegacyCategory(),
        strictCategory: strictCategory,
        openNowOnly: openNowOnly,
        minRating: minRating,
        sellsBeansOnly: sellsBeansOnly,
        sort: sort,
        search: search,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    final res = await fetchNearby(
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      radarMode: radarMode,
      category: strictCategory.toLegacyCategory(),
      openNowOnly: openNowOnly,
      minRating: minRating,
      sellsBeansOnly: sellsBeansOnly,
      sort: sort,
      search: search,
      limit: limit,
    );
    final filter = RadarFilterState(
      radarScope: radarMode,
      strictCategory: strictCategory,
      openNowOnly: openNowOnly,
      minRating: minRating,
      searchQuery: search,
      radiusKm: radiusKm,
    );
    final filtered = res.items.where(filter.matchesPlace).toList();
    return RadarNearbyResult(
      meta: res.meta,
      items: filtered,
      isOfflineFallback: res.isOfflineFallback,
    );
  }

  /// Dipertahankan kompatibel 100% dengan signature asli `fetchNearby` untuk mock/test.
  Future<RadarNearbyResult> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = 10.0,
    RadarAppMode radarMode = RadarAppMode.all,
    CoffeePlaceCategory category = CoffeePlaceCategory.all,
    bool openNowOnly = false,
    double minRating = 0.0,
    bool sellsBeansOnly = false,
    RadarSortMode sort = RadarSortMode.nearest,
    String search = '',
    int limit = 80,
  }) {
    return _fetchNearbyInternal(
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      radarMode: radarMode,
      category: category,
      strictCategory: StrictRadarCategoryX.fromLegacyCategory(category),
      openNowOnly: openNowOnly,
      minRating: minRating,
      sellsBeansOnly: sellsBeansOnly,
      sort: sort,
      search: search,
      limit: limit,
      forceRefresh: false,
    );
  }

  Future<RadarNearbyResult> _fetchNearbyInternal({
    required double lat,
    required double lng,
    required double radiusKm,
    required RadarAppMode radarMode,
    required CoffeePlaceCategory category,
    required StrictRadarCategory strictCategory,
    required bool openNowOnly,
    required double minRating,
    required bool sellsBeansOnly,
    required RadarSortMode sort,
    required String search,
    required int limit,
    required bool forceRefresh,
  }) async {
    final cacheKey = _buildCacheKey(
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      radarMode: radarMode,
      strictCategory: strictCategory,
      openNowOnly: openNowOnly,
      minRating: minRating,
      sellsBeansOnly: sellsBeansOnly,
      sort: sort,
      search: search,
      limit: limit,
    );
    if (!forceRefresh) {
      final cached = _getCached(cacheKey);
      if (cached != null) return cached;
    }

    final filterState = RadarFilterState(
      radarScope: radarMode,
      strictCategory: strictCategory,
      openNowOnly: openNowOnly,
      minRating: minRating,
      searchQuery: search,
      radiusKm: radiusKm,
    );

    if (_api != null) {
      // 1. Utamakan Endpoint Beans Radar R*-Tree Bitmask + Business Priority 5-10km (`/api/v1/beans-radar/nearby`)
      try {
        final raw = await _api.get(
          '/api/v1/beans-radar/nearby',
          receiveTimeout: _primaryTimeout,
          sendTimeout: _fallbackTimeout,
          queryParameters: {
            'lat': lat,
            'lng': lng,
            'radius_km': radiusKm,
            'radar_scope': radarMode.apiValue,
            'strict_category': strictCategory.apiValue,
            'category': category.apiValue,
            if (openNowOnly) 'open_now': true,
            if (minRating > 0) 'min_rating': minRating,
            if (sellsBeansOnly || radarMode == RadarAppMode.beans)
              'sells_beans': true,
            'sort': sort.apiValue,
            if (search.trim().isNotEmpty) 'search': search.trim(),
            'limit': limit,
          },
        );
        if (raw is Map<String, dynamic> && raw['data'] is Map) {
          final data = (raw['data'] as Map).cast<String, dynamic>();
          final meta = RadarSearchMeta.fromJson(data);
          final items = (data['items'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => RadarPlaceCard.fromJson(e.cast<String, dynamic>()))
              .where((p) => p.isBusinessPriority || filterState.matchesPlace(p))
              .toList();
          if (items.isNotEmpty || meta.totalIndexedPlaces > 0) {
            final res = RadarNearbyResult(meta: meta, items: items);
            _putCached(cacheKey, res);
            return res;
          }
        }
      } catch (_) {}

      // 2. Fallback cepat ke Endpoint PostGIS Unified (`/api/v1/radar/nearby`)
      try {
        final raw = await _api.get(
          '/api/v1/radar/nearby',
          receiveTimeout: _fallbackTimeout,
          sendTimeout: _fallbackTimeout,
          queryParameters: {
            'lat': lat,
            'lng': lng,
            'radius_km': radiusKm,
            'mode': radarMode.apiValue,
            if (strictCategory != StrictRadarCategory.all)
              'strict_category': strictCategory.apiValue,
            if (minRating > 0) 'min_rating': minRating,
            if (search.trim().isNotEmpty) 'search': search.trim(),
            'limit': limit,
          },
        );
        if (raw is Map<String, dynamic> && raw['data'] is List) {
          final items = (raw['data'] as List)
              .whereType<Map>()
              .map((e) => RadarPlaceCard.fromJson(e.cast<String, dynamic>()))
              .where(filterState.matchesPlace)
              .where((c) => !sellsBeansOnly || c.sellsRoastBeans)
              .toList();
          _sortCards(items, sort);
          if (items.isNotEmpty) {
            return RadarNearbyResult(
              meta: RadarSearchMeta(
                centerLat: lat,
                centerLng: lng,
                radiusKm: radiusKm,
                queryH3Res7: 'POSTGIS',
                engineLatencyUs: 900,
                cacheTier: 'POSTGIS_GIST_STRICT',
                totalIndexedPlaces: _bundledTotalIndexed,
                totalMatched: items.length,
              ),
              items: items,
            );
          }
        }
      } catch (_) {}
    }

    return _offlineFallback(
      lat: lat,
      lng: lng,
      radiusKm: radiusKm,
      filterState: filterState,
      sellsBeansOnly: sellsBeansOnly,
      sort: sort,
      limit: limit,
    );
  }

  Future<RadarNearbyResult> fetchViewport({
    required double north,
    required double south,
    required double east,
    required double west,
    RadarAppMode radarMode = RadarAppMode.all,
    CoffeePlaceCategory category = CoffeePlaceCategory.all,
    StrictRadarCategory? strictCategory,
    bool openNowOnly = false,
    double minRating = 0.0,
    bool sellsBeansOnly = false,
    int limit = 120,
  }) async {
    final centerLat = (north + south) * 0.5;
    final centerLng = (east + west) * 0.5;
    final effectiveStrictCat = strictCategory ??
        StrictRadarCategoryX.fromLegacyCategory(category);
    final filterState = RadarFilterState(
      radarScope: radarMode,
      strictCategory: effectiveStrictCat,
      openNowOnly: openNowOnly,
      minRating: minRating,
      searchQuery: '',
      radiusKm: 50.0,
    );

    if (_api != null) {
      // 1. Utamakan `/api/v1/beans-radar/viewport` (R*-Tree + Business Priority!)
      try {
        final raw = await _api.get(
          '/api/v1/beans-radar/viewport',
          receiveTimeout: _primaryTimeout,
          sendTimeout: _fallbackTimeout,
          queryParameters: {
            'north': north,
            'south': south,
            'east': east,
            'west': west,
            'radar_scope': radarMode.apiValue,
            'strict_category': effectiveStrictCat.apiValue,
            'category': category.apiValue,
            if (openNowOnly) 'open_now': true,
            if (minRating > 0) 'min_rating': minRating,
            if (sellsBeansOnly || radarMode == RadarAppMode.beans)
              'sells_beans': true,
            'limit': limit,
          },
        );
        if (raw is Map<String, dynamic> && raw['data'] is Map) {
          final data = (raw['data'] as Map).cast<String, dynamic>();
          final meta = RadarSearchMeta.fromJson(data);
          final items = (data['items'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => RadarPlaceCard.fromJson(e.cast<String, dynamic>()))
              .where((p) => p.isBusinessPriority || filterState.matchesPlace(p))
              .toList();
          if (items.isNotEmpty || meta.totalIndexedPlaces > 0) {
            return RadarNearbyResult(meta: meta, items: items);
          }
        }
      } catch (_) {}

      // 2. Fallback ke `/api/v1/radar/viewport`
      try {
        final raw = await _api.get(
          '/api/v1/radar/viewport',
          receiveTimeout: _fallbackTimeout,
          sendTimeout: _fallbackTimeout,
          queryParameters: {
            'north': north,
            'south': south,
            'east': east,
            'west': west,
            'mode': radarMode.apiValue,
            if (effectiveStrictCat != StrictRadarCategory.all)
              'strict_category': effectiveStrictCat.apiValue,
            if (minRating > 0) 'min_rating': minRating,
            'limit': limit,
          },
        );
        if (raw is Map<String, dynamic> && raw['data'] is List) {
          final items = (raw['data'] as List)
              .whereType<Map>()
              .map((e) => RadarPlaceCard.fromJson(e.cast<String, dynamic>()))
              .where(filterState.matchesPlace)
              .where((c) => !sellsBeansOnly || c.sellsRoastBeans)
              .toList();
          if (items.isNotEmpty) {
            return RadarNearbyResult(
              meta: RadarSearchMeta(
                centerLat: centerLat,
                centerLng: centerLng,
                radiusKm: 25.0,
                queryH3Res7: 'POSTGIS_VIEWPORT',
                engineLatencyUs: 1200,
                cacheTier: 'POSTGIS_GIST_STRICT',
                totalIndexedPlaces: _bundledTotalIndexed,
                totalMatched: items.length,
              ),
              items: items,
            );
          }
        }
      } catch (_) {}
    }

    return _offlineFallback(
      lat: centerLat,
      lng: centerLng,
      radiusKm: 50.0,
      filterState: filterState,
      sellsBeansOnly: sellsBeansOnly,
      sort: RadarSortMode.nearest,
      limit: limit,
    );
  }

  Future<RadarPlaceDetail?> fetchPlaceDetail(
    String placeId, {
    required double originLat,
    required double originLng,
  }) async {
    if (_api != null) {
      try {
        final raw = await _api.get(
          '/api/v1/beans-radar/places/$placeId',
          receiveTimeout: _primaryTimeout,
          queryParameters: {'lat': originLat, 'lng': originLng},
        );
        if (raw is Map<String, dynamic> && raw['data'] is Map) {
          return RadarPlaceDetail.fromJson(
            (raw['data'] as Map).cast<String, dynamic>(),
          );
        }
      } catch (_) {}
    }
    return null;
  }

  Future<bool?> toggleFavorite(String placeId) async {
    if (_api == null) return null;
    try {
      final raw = await _api.post('/api/v1/beans-radar/places/$placeId/favorite');
      if (raw is Map<String, dynamic> && raw['data'] is Map) {
        return (raw['data'] as Map)['is_favorite'] == true;
      }
    } catch (_) {}
    return null;
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<void> trackBusinessRadarEvent(
    String placeId,
    String eventType,
  ) async {
    if (_api == null) return;
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (!_uuidPattern.hasMatch(placeId)) return;
    try {
      await _api.post(
        '/api/v1/business-radar/track-event',
        body: {
          'place_id': placeId,
          'event_type': eventType,
        },
      );
    } catch (_) {}
  }

  void _sortCards(List<RadarPlaceCard> cards, RadarSortMode sort) {
    cards.sort((a, b) {
      if (a.isBusinessPriority != b.isBusinessPriority) {
        return a.isBusinessPriority ? -1 : 1;
      }
      if (sort == RadarSortMode.rating) {
        return b.bayesianScore.compareTo(a.bayesianScore);
      }
      return a.distanceMeters.compareTo(b.distanceMeters);
    });
  }

  Future<RadarNearbyResult> _offlineFallback({
    required double lat,
    required double lng,
    required double radiusKm,
    required RadarFilterState filterState,
    required bool sellsBeansOnly,
    required RadarSortMode sort,
    required int limit,
  }) async {
    final bundledRaw = await _loadBundledPlaces();
    final merged = <RadarPlaceCard>[];
    final seenNames = <String>{};

    for (final r in RoasteryCatalog.list) {
      final c = RadarPlaceCard.fromRoasteryFallback(
        roastery: r,
        originLat: lat,
        originLng: lng,
      );
      seenNames.add('${c.name.toLowerCase()}|${c.latitude.toStringAsFixed(3)}');
      merged.add(c);
    }

    for (final item in bundledRaw) {
      final c = RadarPlaceCard.fromCompactAssetJson(
        item,
        originLat: lat,
        originLng: lng,
      );
      final k = '${c.name.toLowerCase()}|${c.latitude.toStringAsFixed(3)}';
      if (seenNames.add(k)) {
        merged.add(c);
      }
    }

    final filtered = merged
        .where((c) => c.distanceMeters <= radiusKm * 1000.0)
        .where(filterState.matchesPlace)
        .where((c) => !sellsBeansOnly || c.sellsRoastBeans)
        .toList();

    _sortCards(filtered, sort);
    final limited = filtered.take(limit).toList();

    return RadarNearbyResult(
      isOfflineFallback: true,
      meta: RadarSearchMeta(
        centerLat: lat,
        centerLng: lng,
        radiusKm: radiusKm,
        queryH3Res7: 'LOCAL_10K_INDEX',
        engineLatencyUs: 650,
        cacheTier: 'OFFLINE_NATIONWIDE',
        totalIndexedPlaces: _bundledTotalIndexed > merged.length
            ? _bundledTotalIndexed
            : merged.length,
        totalMatched: limited.length,
      ),
      items: limited,
    );
  }
}

final beansRadarRepositoryProvider = Provider<BeansRadarRepository>((ref) {
  final dio = ref.watch(dioClientProvider);
  return BeansRadarRepository(api: RustApiClient(dio: dio));
});
