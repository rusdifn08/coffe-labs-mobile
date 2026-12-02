import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../theme/app_theme.dart';

class AdminPriorityPlace {
  final String id;
  final String name;
  final String category;
  final String city;
  final String badgeLabel;
  final double boostRadiusKm;
  final bool cafeRadar;
  final bool beansRadar;
  final bool effectivelyActive;
  final DateTime? validUntil;

  const AdminPriorityPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.city,
    required this.badgeLabel,
    required this.boostRadiusKm,
    required this.cafeRadar,
    required this.beansRadar,
    required this.effectivelyActive,
    this.validUntil,
  });

  factory AdminPriorityPlace.fromJson(Map<String, dynamic> j) {
    final epoch = (j['subscription_valid_until_epoch'] as num?)?.toInt() ?? 0;
    return AdminPriorityPlace(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      city: (j['city'] ?? '').toString(),
      badgeLabel: (j['badge_label'] ?? 'Rekomendasi').toString(),
      boostRadiusKm: (j['boost_radius_km'] as num?)?.toDouble() ?? 7.0,
      cafeRadar: j['cafe_radar'] == true,
      beansRadar: j['beans_radar'] == true,
      effectivelyActive: j['effectively_active'] == true,
      validUntil: epoch > 0
          ? DateTime.fromMillisecondsSinceEpoch(epoch * 1000)
          : null,
    );
  }
}

final adminPriorityPlacesProvider =
    FutureProvider.autoDispose<List<AdminPriorityPlace>>((ref) async {
  final dio = ref.watch(dioClientProvider);
  final resp = await dio.get<Map<String, dynamic>>(
    '/api/v1/business-radar/admin/priority-places',
  );
  final data = resp.data?['data'];
  final list = (data is Map ? data['items'] : null) as List? ?? const [];
  return list
      .whereType<Map>()
      .map((e) => AdminPriorityPlace.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

/// Admin: audit semua toko/cafe yang mengaktifkan Prioritas Cafe & Beans Radar.
class AdminRadarPriorityScreen extends ConsumerWidget {
  const AdminRadarPriorityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminPriorityPlacesProvider);
    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        title: const Text('Prioritas Cafe & Beans Radar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(adminPriorityPlacesProvider),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              e is DioException && e.response?.statusCode == 403
                  ? 'Hanya Admin yang dapat melihat daftar ini.'
                  : 'Gagal memuat data prioritas: $e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Text('Belum ada toko dengan prioritas radar aktif.'),
            );
          }
          final active = items.where((e) => e.effectivelyActive).length;
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(adminPriorityPlacesProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Text(
                    '${items.length} toko prioritas • $active aktif efektif '
                    '• ${items.length - active} langganan kedaluwarsa',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                  );
                }
                return _PriorityTile(place: items[i - 1]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _PriorityTile extends StatelessWidget {
  final AdminPriorityPlace place;
  const _PriorityTile({required this.place});

  @override
  Widget build(BuildContext context) {
    final ok = place.effectivelyActive;
    final color = ok ? const Color(0xFF059669) : const Color(0xFFB91C1C);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(place.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ok ? 'AKTIF' : 'KEDALUWARSA',
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${place.category} • ${place.city}',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _chip('✓ ${place.badgeLabel}'),
              if (place.cafeRadar) _chip('Cafe Radar'),
              if (place.beansRadar) _chip('Beans Radar'),
              _chip('Radius ${place.boostRadiusKm.toStringAsFixed(0)} km'),
              if (place.validUntil != null)
                _chip(
                    's/d ${place.validUntil!.day}/${place.validUntil!.month}/${place.validUntil!.year}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.bgCream,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(t,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
      );
}
