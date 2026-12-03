import 'package:dio/dio.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/models/social_profile_models.dart';
import '../../domain/models/social_thread_models.dart';

class _DirectoryCacheBucket {
  final List<ProfileDirectoryEntry> items;
  final String? nextCursor;
  final bool hasMore;
  final DateTime cachedAt;

  const _DirectoryCacheBucket({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
    required this.cachedAt,
  });
}

class SocialProfileApiService {
  static const Duration _directoryCacheTtl = Duration(seconds: 45);
  static const Duration _profileCacheTtl = Duration(seconds: 30);
  final Dio _dio;
  final Map<String, ProfileDirectoryEntry> _knownProfilesById = {};
  final Map<String, _DirectoryCacheBucket> _queryCache = {};
  final Map<String, ({MaterializedProfileView profile, DateTime cachedAt})>
      _profileCache = {};

  SocialProfileApiService(this._dio);

  static String normalizeDirectoryQuery(String? raw) {
    var s = (raw ?? '').trim().toLowerCase();
    while (true) {
      if (s.startsWith('@') || s.startsWith('#')) {
        s = s.substring(1).trimLeft();
        continue;
      }
      if (s.startsWith('id:')) {
        s = s.substring(3).trimLeft();
        continue;
      }
      if (s.startsWith('barista:')) {
        s = s.substring(8).trimLeft();
        continue;
      }
      if (s.startsWith('uid:')) {
        s = s.substring(4).trimLeft();
        continue;
      }
      break;
    }
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String compactSearchToken(String? raw) {
    return (raw ?? '')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static String? extractBaristaIdHex(String? raw) {
    var clean = normalizeDirectoryQuery(raw);
    for (final prefix in const ['cfl-', 'cfl ', 'id-', 'id ']) {
      if (clean.startsWith(prefix)) {
        clean = clean.substring(prefix.length).trimLeft();
        break;
      }
    }
    final compact = compactSearchToken(clean);
    if (compact.length >= 4 &&
        compact.length <= 32 &&
        RegExp(r'^[a-f0-9]+$').hasMatch(compact)) {
      return compact;
    }
    return null;
  }

  static String formatBaristaId(String userId) {
    final compact = compactSearchToken(userId).toUpperCase();
    if (compact.isEmpty) return 'CFL-BARISTA';
    final short = compact.length >= 8 ? compact.substring(0, 8) : compact;
    return 'CFL-$short';
  }

  static int _boundedLevenshtein(String a, String b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 0; i < a.length; i++) {
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        final del = prev[j + 1] + 1;
        final ins = curr[j] + 1;
        final sub = prev[j] + cost;
        curr[j + 1] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }

  static double _similarityRatio(String a, String b) {
    final maxLen = a.length > b.length ? a.length : b.length;
    if (maxLen == 0) return 1.0;
    return 1.0 - (_boundedLevenshtein(a, b) / maxLen);
  }

  /// Memberi skor relevansi pencarian Barista berdasarkan username, displayName,
  /// Barista ID (`userId` / `CFL-...`), normalisasi pemisah, multi-token, & toleransi typo.
  static int? scoreProfileEntry(ProfileDirectoryEntry entry, String rawQuery) {
    final clean = normalizeDirectoryQuery(rawQuery);
    if (clean.isEmpty) return 100;

    final u = entry.username.trim().toLowerCase();
    final d = entry.displayName.trim().toLowerCase();
    final r = entry.baristaRankTitle.trim().toLowerCase();
    final b = entry.bio.trim().toLowerCase();
    final idLow = entry.userId.trim().toLowerCase();
    final idCompact = compactSearchToken(idLow);
    final compactQ = compactSearchToken(clean);
    final hexQ = extractBaristaIdHex(clean);

    var best = 0;

    if (hexQ != null) {
      if (idCompact == hexQ || idLow == clean) {
        best = best < 1000 ? 1000 : best;
      } else if (idCompact.startsWith(hexQ)) {
        best = best < 960 ? 960 : best;
      } else if (idCompact.contains(hexQ)) {
        best = best < 820 ? 820 : best;
      }
    }

    if (u == clean || d == clean) {
      best = best < 980 ? 980 : best;
    }
    if (u.startsWith(clean)) {
      best = best < 920 ? 920 : best;
    }
    if (d.startsWith(clean)) {
      best = best < 900 ? 900 : best;
    }

    final uCmp = compactSearchToken(u);
    final dCmp = compactSearchToken(d);
    if (compactQ.isNotEmpty) {
      if (uCmp == compactQ || dCmp == compactQ) {
        best = best < 950 ? 950 : best;
      } else if (uCmp.startsWith(compactQ) || dCmp.startsWith(compactQ)) {
        best = best < 870 ? 870 : best;
      } else if (uCmp.contains(compactQ) || dCmp.contains(compactQ)) {
        best = best < 760 ? 760 : best;
      }
    }

    if (u.contains(clean) || d.contains(clean)) {
      best = best < 790 ? 790 : best;
    } else if (r.contains(clean) || b.contains(clean)) {
      best = best < 540 ? 540 : best;
    }

    final tokens = clean.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.length > 1) {
      final combined = '$u $d $r $b $idLow $idCompact';
      final allMatch = tokens.every((tok) {
        final tokCmp = compactSearchToken(tok);
        return combined.contains(tok) ||
            (tokCmp.isNotEmpty &&
                (uCmp.contains(tokCmp) ||
                    dCmp.contains(tokCmp) ||
                    idCompact.contains(tokCmp)));
      });
      if (allMatch) {
        best = best < 840 ? 840 : best;
      }
    }

    if (best == 0 && compactQ.length >= 3) {
      final words = '$u $d'
          .split(RegExp(r'[^a-z0-9]+'))
          .where((w) => w.isNotEmpty);
      for (final w in words) {
        final sim = _similarityRatio(compactQ, w);
        if (sim >= 0.68) {
          final simScore = (sim * 700).round();
          if (simScore > best) best = simScore;
        }
      }
      if (dCmp.isNotEmpty) {
        final simFull = _similarityRatio(compactQ, dCmp);
        if (simFull >= 0.66) {
          final simScore = (simFull * 690).round();
          if (simScore > best) best = simScore;
        }
      }
    }

    return best > 0 ? best : null;
  }

  static List<ProfileDirectoryEntry> sortAndRankProfiles(
    Iterable<ProfileDirectoryEntry> entries,
    String? rawQuery,
  ) {
    final clean = normalizeDirectoryQuery(rawQuery);
    final scored = <({ProfileDirectoryEntry entry, int score})>[];
    for (final entry in entries) {
      if (clean.isEmpty) {
        scored.add((entry: entry, score: 100));
      } else {
        final s = scoreProfileEntry(entry, clean);
        if (s != null) {
          scored.add((entry: entry, score: s));
        }
      }
    }

    scored.sort((a, b) {
      if (a.score != b.score) return b.score.compareTo(a.score);
      final xpCmp = b.entry.totalXp.compareTo(a.entry.totalXp);
      if (xpCmp != 0) return xpCmp;
      return a.entry.username
          .toLowerCase()
          .compareTo(b.entry.username.toLowerCase());
    });
    return scored.map((e) => e.entry).toList();
  }

  void rememberProfiles(Iterable<ProfileDirectoryEntry> entries) {
    for (final entry in entries) {
      if (entry.userId.isEmpty) continue;
      final existing = _knownProfilesById[entry.userId];
      if (existing == null ||
          entry.totalXp >= existing.totalXp ||
          (existing.bio.isEmpty && entry.bio.isNotEmpty)) {
        _knownProfilesById[entry.userId] = entry;
      }
    }
  }

  /// Pencarian instan di RAM L1 terhadap seluruh akun Coffee Labs yang sudah pernah dimuat.
  List<ProfileDirectoryEntry> searchCachedProfiles(String? rawQuery) {
    if (_knownProfilesById.isEmpty) return const [];
    return sortAndRankProfiles(_knownProfilesById.values, rawQuery);
  }

  CursorPaginatedResult<ProfileDirectoryEntry>? getFreshQueryCache(
    String? query, {
    int limit = 30,
  }) {
    final key = '${normalizeDirectoryQuery(query)}:$limit';
    final hit = _queryCache[key];
    if (hit == null) return null;
    if (DateTime.now().difference(hit.cachedAt) > _directoryCacheTtl) {
      _queryCache.remove(key);
      return null;
    }
    return CursorPaginatedResult(
      items: hit.items,
      nextCursor: hit.nextCursor,
      hasMore: hit.hasMore,
    );
  }

  void updateCachedFollowState(
    String userId, {
    required bool isFollowed,
    required int followersCount,
  }) {
    final existing = _knownProfilesById[userId];
    if (existing == null) return;
    final updated = existing.copyWith(
      isFollowedByViewer: isFollowed,
      followersCount: followersCount,
    );
    _knownProfilesById[userId] = updated;
    for (final key in _queryCache.keys.toList()) {
      final bucket = _queryCache[key]!;
      _queryCache[key] = _DirectoryCacheBucket(
        items: bucket.items
            .map((e) => e.userId == userId ? updated : e)
            .toList(),
        nextCursor: bucket.nextCursor,
        hasMore: bucket.hasMore,
        cachedAt: bucket.cachedAt,
      );
    }
  }

  Future<CursorPaginatedResult<ProfileDirectoryEntry>> exploreProfiles({
    String? query,
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final clean = normalizeDirectoryQuery(query);
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/profiles',
      queryParameters: {
        if (clean.isNotEmpty) 'q': clean,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
      },
      cancelToken: cancelToken,
      options: Options(
        receiveTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
      ),
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProfileDirectoryEntry.fromJson)
        .toList();

    for (final entry in items) {
      _knownProfilesById[entry.userId] = entry;
    }

    final result = CursorPaginatedResult(
      items: items,
      nextCursor: data['next_cursor'] as String?,
      hasMore: data['has_more'] == true,
    );
    if (cursor == null || cursor.isEmpty) {
      if (_queryCache.length >= 40) {
        _queryCache.clear();
      }
      _queryCache['$clean:$limit'] = _DirectoryCacheBucket(
        items: result.items,
        nextCursor: result.nextCursor,
        hasMore: result.hasMore,
        cachedAt: DateTime.now(),
      );
    }
    return result;
  }

  MaterializedProfileView? getFreshProfileCache(String targetUserOrUsername) {
    final clean = normalizeDirectoryQuery(targetUserOrUsername);
    final hit = _profileCache[clean];
    if (hit == null) return null;
    if (DateTime.now().difference(hit.cachedAt) > _profileCacheTtl) {
      _profileCache.remove(clean);
      return null;
    }
    return hit.profile;
  }

  Future<MaterializedProfileView> getProfile(
    String targetUserOrUsername, {
    bool forceRefresh = false,
  }) async {
    final trimmed = targetUserOrUsername.trim();
    final clean = normalizeDirectoryQuery(trimmed);
    if (clean.isEmpty) {
      throw const ApiException(
        message: 'Username atau ID akun tidak valid.',
        statusCode: 400,
      );
    }

    if (!forceRefresh) {
      final hit = getFreshProfileCache(trimmed);
      if (hit != null) return hit;
    }

    final safeTarget = Uri.encodeComponent(trimmed);
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/v1/social/profiles/$safeTarget',
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 8),
        ),
      );
      final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
      final profile = MaterializedProfileView.fromJson(data);
      final entry = (profile: profile, cachedAt: DateTime.now());
      _profileCache[clean] = entry;
      _profileCache[profile.userId.toLowerCase()] = entry;
      if (profile.username.isNotEmpty) {
        _profileCache[profile.username.toLowerCase()] = entry;
      }
      _knownProfilesById[profile.userId] = ProfileDirectoryEntry(
        userId: profile.userId,
        username: profile.username,
        displayName: profile.displayName,
        bio: profile.bio,
        avatarUrl: profile.avatarUrl,
        accountTier: profile.accountTier,
        totalXp: profile.totalXp,
        baristaLevel: profile.baristaLevel,
        baristaRankTitle: profile.baristaRankTitle,
        followersCount: profile.followersCount,
        totalThreadsCount: profile.totalThreadsCount,
        recentBrewSnapshot: profile.recentBrewSnapshot,
        isFollowedByViewer: profile.isFollowedByViewer,
      );
      return profile;
    } on DioException catch (e) {
      final stale = _profileCache[clean];
      if (stale != null && (e.response?.statusCode ?? 500) >= 500) {
        return stale.profile;
      }
      throw GlobalErrorAndLoggingInterceptor.mapDioException(e);
    }
  }

  Future<MaterializedProfileView> updateMyProfile({
    String? displayName,
    String? bio,
    String? avatarUrl,
    String? bannerUrl,
    RecentBrewSnapshot? recentBrewSnapshot,
  }) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/v1/social/profiles/me',
      data: {
        'display_name': ?displayName,
        'bio': ?bio,
        'avatar_url': ?avatarUrl,
        'banner_url': ?bannerUrl,
        if (recentBrewSnapshot != null)
          'recent_brew_snapshot': recentBrewSnapshot.toJson(),
      },
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    return MaterializedProfileView.fromJson(data);
  }

  Future<FollowToggleResult> toggleFollow(String targetUserOrUsername) async {
    final safeTarget = Uri.encodeComponent(targetUserOrUsername.trim());
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/social/profiles/$safeTarget/follow',
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    return FollowToggleResult.fromJson(data);
  }

  Future<List<ProfileDirectoryEntry>> getFollowers(
    String targetUserOrUsername,
  ) async {
    final safeTarget = Uri.encodeComponent(targetUserOrUsername.trim());
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/profiles/$safeTarget/followers',
    );
    final list = res.data?['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ProfileDirectoryEntry.fromJson)
        .toList();
  }

  Future<List<ProfileDirectoryEntry>> getFollowing(
    String targetUserOrUsername,
  ) async {
    final safeTarget = Uri.encodeComponent(targetUserOrUsername.trim());
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/profiles/$safeTarget/following',
    );
    final list = res.data?['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ProfileDirectoryEntry.fromJson)
        .toList();
  }

  Future<CursorPaginatedResult<SocialThreadItem>> getProfileTabThreads({
    required String targetUserOrUsername,
    required ProfileFeedTab tab,
    String? cursor,
    int limit = 20,
  }) async {
    final safeTarget = Uri.encodeComponent(targetUserOrUsername.trim());
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/profiles/$safeTarget/threads',
      queryParameters: {
        'tab': tab.wireValue,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
      },
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SocialThreadItem.fromJson)
        .toList();
    return CursorPaginatedResult(
      items: items,
      nextCursor: data['next_cursor'] as String?,
      hasMore: data['has_more'] == true,
    );
  }

  Future<CursorPaginatedResult<SocialThreadItem>> getGlobalTimeline({
    String scope = 'for_you',
    String? cursor,
    int limit = 20,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/threads/timeline',
      queryParameters: {
        'scope': scope,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'limit': limit,
      },
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    final items = (data['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SocialThreadItem.fromJson)
        .toList();
    return CursorPaginatedResult(
      items: items,
      nextCursor: data['next_cursor'] as String?,
      hasMore: data['has_more'] == true,
    );
  }

  Future<ThreadDetailResponse> getThreadDetail(String threadId) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/social/threads/$threadId',
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    return ThreadDetailResponse.fromJson(data);
  }

  Future<SocialThreadItem> createThread({
    required String kind,
    required String bodyText,
    String? parentThreadId,
    String? quotedThreadId,
    List<MediaAttachmentItem> mediaUrls = const [],
    ThreadAttachment? attachment,
    RecentBrewSnapshot? recentBrewSnapshot,
    bool pinOnProfile = false,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/social/threads',
      data: {
        'kind': kind,
        'body_text': bodyText,
        'parent_thread_id': ?parentThreadId,
        'quoted_thread_id': ?quotedThreadId,
        'media_urls': mediaUrls.map((m) => m.toJson()).toList(),
        if (attachment != null) 'attachment': attachment.toWireJson(),
        if (recentBrewSnapshot != null)
          'recent_brew_snapshot': recentBrewSnapshot.toJson(),
        'pin_on_profile': pinOnProfile,
      },
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    return SocialThreadItem.fromJson(data);
  }

  Future<Map<String, dynamic>> toggleLike(String threadId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/social/threads/$threadId/like',
    );
    return res.data?['data'] as Map<String, dynamic>? ?? const {};
  }

  Future<Map<String, dynamic>> toggleRepost(String threadId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/social/threads/$threadId/repost',
    );
    return res.data?['data'] as Map<String, dynamic>? ?? const {};
  }

  Future<Map<String, dynamic>> recordTryRecipe(String threadId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/social/threads/$threadId/try-recipe',
    );
    return res.data?['data'] as Map<String, dynamic>? ?? const {};
  }

  Future<void> deleteThread(String threadId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/api/v1/social/threads/$threadId/delete',
    );
  }
}

class CursorPaginatedResult<T> {
  final List<T> items;
  final String? nextCursor;
  final bool hasMore;

  const CursorPaginatedResult({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });
}
