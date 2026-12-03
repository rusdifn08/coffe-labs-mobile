import 'package:coffee_hub_mobile/features/communities/domain/community_models.dart';
import 'package:coffee_hub_mobile/features/communities/presentation/controllers/communities_controllers.dart';
import 'package:coffee_hub_mobile/features/communities/presentation/widgets/community_club_search_sliver.dart';
import 'package:coffee_hub_mobile/features/social/widgets/social_threads_tab_views.dart';
import 'package:coffee_hub_mobile/features/social_chat/data/services/chat_api_service.dart';
import 'package:coffee_hub_mobile/features/social_chat/domain/chat_protocol.dart';
import 'package:coffee_hub_mobile/features/social_chat/presentation/controllers/chat_controllers.dart';
import 'package:coffee_hub_mobile/features/social_profile_feed/data/services/social_profile_api_service.dart';
import 'package:coffee_hub_mobile/features/social_profile_feed/domain/models/social_profile_models.dart';
import 'package:coffee_hub_mobile/features/social_profile_feed/presentation/controllers/social_profile_controllers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SearchFakeProfileApi extends SocialProfileApiService {
  _SearchFakeProfileApi() : super(Dio());

  static const _profiles = <ProfileDirectoryEntry>[
    ProfileDirectoryEntry(
      userId: '8f2a1c3d-4411-4abc-9900-112233445566',
      username: 'rusdifn08',
      displayName: 'Rusdi Brew',
      bio: 'Manual Brew Enthusiast',
      accountTier: 'Business',
      totalXp: 850,
      baristaLevel: 18,
      baristaRankTitle: 'Pour-Over Artisan',
      followersCount: 40,
      totalThreadsCount: 11,
    ),
    ProfileDirectoryEntry(
      userId: 'a1b2c3d4-9988-4def-8811-665544332211',
      username: 'risa_barista',
      displayName: 'Risa Putri',
      bio: 'Sensory & Latte Art',
      accountTier: 'Pro',
      totalXp: 640,
      baristaLevel: 14,
      baristaRankTitle: 'Pour-Over Artisan',
      followersCount: 25,
      totalThreadsCount: 7,
    ),
  ];

  @override
  Future<CursorPaginatedResult<ProfileDirectoryEntry>> exploreProfiles({
    String? query,
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final ranked = SocialProfileApiService.sortAndRankProfiles(_profiles, query);
    rememberProfiles(_profiles);
    return CursorPaginatedResult(items: ranked, nextCursor: null, hasMore: false);
  }
}

class _SearchFakeChatApi extends ChatApiService {
  _SearchFakeChatApi() : super(Dio());

  @override
  Future<List<ChatPeerDto>> searchPeers({
    String? query,
    int limit = 20,
    CancelToken? cancelToken,
  }) async =>
      const [];
}

class _FakeExploreClubs extends ExploreCommunitiesController {
  @override
  Future<DiscoverCommunitiesResponse> build({String? query}) async {
    final clubs = [
      CommunitySummary(
        id: 'c1111111-2222-3333-4444-555555555555',
        handleSlug: 'v60-bandung-slowbar',
        name: 'V60 Bandung Slowbar',
        description: 'Diskusi pour over & resep filter harian',
        privacyLevel: 'PUBLIC',
        ownerId: '8f2a1c3d-4411-4abc-9900-112233445566',
        focusTags: const ['V60', 'ManualBrew'],
        membersCount: 42,
        threadsCount: 18,
        sharedRecipesCount: 12,
        totalClubXp: 1500,
        isMember: false,
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
    final filtered = (query == null || query.trim().isEmpty)
        ? clubs
        : clubs
            .where((c) => CommunityClubSearchSliver.matchesClub(c, query))
            .toList();
    return DiscoverCommunitiesResponse(
      myClubs: const [],
      discoverClubs: filtered,
      hasMore: false,
    );
  }
}

void main() {
  group('SocialProfileApiService multi-signal search & Barista ID lookup', () {
    test('matches separator-stripped names, typo tolerance, and Barista ID', () {
      const entries = _SearchFakeProfileApi._profiles;

      // Exact + compact spacing match (`rusdi fn` -> `rusdifn08`)
      final rusdiMatches =
          SocialProfileApiService.sortAndRankProfiles(entries, 'rusdi fn');
      expect(rusdiMatches.map((e) => e.username), contains('rusdifn08'));

      // Name search (`risa` and typo `risha`)
      final risaMatches =
          SocialProfileApiService.sortAndRankProfiles(entries, 'risa');
      expect(risaMatches.first.username, 'risa_barista');

      final risaTypo =
          SocialProfileApiService.sortAndRankProfiles(entries, 'risha');
      expect(risaTypo.first.username, 'risa_barista');

      // Barista ID lookup (`CFL-8F2A1C3D`, `id:a1b2c3d4`, `a1b2c3d4`)
      final rusdiById = SocialProfileApiService.sortAndRankProfiles(
        entries,
        'CFL-8F2A1C3D',
      );
      expect(rusdiById, hasLength(1));
      expect(rusdiById.first.username, 'rusdifn08');

      final risaById = SocialProfileApiService.sortAndRankProfiles(
        entries,
        'id:a1b2c3d4',
      );
      expect(risaById, hasLength(1));
      expect(risaById.first.username, 'risa_barista');
    });
  });

  group('SocialThreadsSearchTab UI: Barista ID badge & Grup / Coffee Club tab', () {
    testWidgets(
      'displays 3 search tabs including Grup & Club and renders Barista ID chips',
      (tester) async {
        final ctrl = TextEditingController();
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              socialProfileApiServiceProvider
                  .overrideWithValue(_SearchFakeProfileApi()),
              chatApiServiceProvider.overrideWithValue(_SearchFakeChatApi()),
              exploreCommunitiesControllerProvider.overrideWith2(
                (_) => _FakeExploreClubs(),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: SocialThreadsSearchTab(
                  searchController: ctrl,
                  searchQuery: '',
                  currentUsername: 'viewer_other',
                  allPosts: const [],
                  filteredPosts: const [],
                  onSearchChanged: (_) {},
                  onClearSearch: () {},
                  onOpenBasecamp: () {},
                  onToggleLike: (_) {},
                  onOpenComments: (_) {},
                  onToggleRepost: (_) {},
                  onToggleSave: (_) {},
                  onBrewRecipe: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Akun Coffee Labs'), findsOneWidget);
        expect(find.text('Grup & Club'), findsOneWidget);
        expect(find.text('Postingan & Jelajah'), findsOneWidget);

        // Verifikasi ID Barista tampil di baris akun pencarian
        expect(find.text('CFL-8F2A1C3D'), findsOneWidget);
        expect(find.text('CFL-A1B2C3D4'), findsOneWidget);

        // Pindah ke tab Grup & Club
        await tester.tap(find.text('Grup & Club'));
        await tester.pumpAndSettle();

        expect(find.text('V60 Bandung Slowbar'), findsOneWidget);
        expect(find.byKey(const Key('social_search_join_club_btn')), findsOneWidget);
        expect(find.byKey(const Key('social_search_create_club_btn')), findsOneWidget);
      },
    );
  });
}
