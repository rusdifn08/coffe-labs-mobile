import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../theme/app_theme.dart';
import '../../../social_profile_feed/data/services/social_profile_api_service.dart';
import '../../domain/community_models.dart';
import '../controllers/communities_controllers.dart';
import 'create_club_sheet.dart';
import 'join_club_by_secret_id_sheet.dart';

/// Sliver pencarian & jelajah Coffee Club / Grup langsung di dalam tab Social Coffee.
class CommunityClubSearchSliver extends ConsumerWidget {
  final String searchQuery;
  final VoidCallback? onResetSearch;

  const CommunityClubSearchSliver({
    super.key,
    required this.searchQuery,
    this.onResetSearch,
  });

  static bool matchesClub(CommunitySummary club, String rawQuery) {
    final clean = SocialProfileApiService.normalizeDirectoryQuery(rawQuery);
    if (clean.isEmpty) return true;
    final compactQ = SocialProfileApiService.compactSearchToken(clean);
    final hay = [
      club.name,
      club.handleSlug,
      club.description,
      club.id,
      SocialProfileApiService.compactSearchToken(club.id),
      ...club.focusTags,
    ].join(' ').toLowerCase();
    if (hay.contains(clean)) return true;
    if (compactQ.isNotEmpty) {
      final compactHay = SocialProfileApiService.compactSearchToken(
        '${club.name} ${club.handleSlug} ${club.id}',
      );
      if (compactHay.contains(compactQ)) return true;
    }
    final tokens = clean.split(' ').where((t) => t.isNotEmpty);
    return tokens.every((tok) => hay.contains(tok));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cleanQuery = searchQuery.trim();
    final asyncClubs = ref.watch(
      exploreCommunitiesControllerProvider(
        query: cleanQuery.isEmpty ? null : cleanQuery,
      ),
    );

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('social_search_join_club_btn'),
                  onPressed: () => JoinClubBySecretIdSheet.show(context),
                  icon: const Icon(CupertinoIcons.lock_rotation_open, size: 16),
                  label: const Text(
                    'Gabung Kode / ID',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.borderWarm),
                    backgroundColor: AppTheme.surfaceWhite,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('social_search_create_club_btn'),
                  onPressed: () => CreateClubSheet.show(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Buat Coffee Club',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          asyncClubs.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBrown),
              ),
            ),
            error: (err, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Column(
                children: [
                  Text(
                    err.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(
                      exploreCommunitiesControllerProvider(
                        query: cleanQuery.isEmpty ? null : cleanQuery,
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.refresh, size: 15),
                    label: const Text('Muat Ulang Grup'),
                  ),
                ],
              ),
            ),
            data: (res) {
              final filteredMy = res.myClubs
                  .where((c) => matchesClub(c, cleanQuery))
                  .toList();
              final myIds = filteredMy.map((c) => c.id).toSet();
              final discover = res.discoverClubs
                  .where((c) => !myIds.contains(c.id))
                  .toList();

              if (filteredMy.isEmpty && discover.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        CupertinoIcons.person_3_fill,
                        size: 38,
                        color: AppTheme.primaryBrown,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        cleanQuery.isNotEmpty
                            ? 'Belum ada Grup / Coffee Club yang cocok dengan "$cleanQuery"'
                            : 'Belum ada Grup / Coffee Club yang tersedia.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Coba cari nama grup, topik seduh (#V60 / Espresso), atau pakai tombol Buat Coffee Club di atas.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                      if (cleanQuery.isNotEmpty && onResetSearch != null) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: onResetSearch,
                          child: const Text('Reset Pencarian'),
                        ),
                      ],
                    ],
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (filteredMy.isNotEmpty) ...[
                    const Text(
                      'Grup / Coffee Club Saya',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...filteredMy.map((c) => _ClubResultCard(club: c)),
                    const SizedBox(height: 12),
                  ],
                  if (discover.isNotEmpty) ...[
                    const Text(
                      'Jelajahi Grup Komunitas',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...discover.map((c) => _ClubResultCard(club: c)),
                  ],
                ],
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _ClubResultCard extends StatelessWidget {
  final CommunitySummary club;

  const _ClubResultCard({required this.club});

  @override
  Widget build(BuildContext context) {
    final shortClubId = SocialProfileApiService.compactSearchToken(club.id)
        .padRight(6, '0')
        .substring(0, 6)
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          if (GoRouter.maybeOf(context) != null) {
            context.push('/social/clubs/${club.id}');
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  CupertinoIcons.person_3_fill,
                  color: AppTheme.primaryBrown,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.bgCream,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppTheme.borderWarm),
                          ),
                          child: Text(
                            'ID:$shortClubId',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryBrown,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${club.handleSlug} • ${club.membersCount} anggota',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    if (club.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        club.description.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                    if (club.focusTags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: club.focusTags.take(3).map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBrown.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '#$tag',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryBrown,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
