import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../../theme/app_theme.dart';

class PinLocationPickerModal extends StatefulWidget {
  final double initialLat;
  final double initialLng;

  const PinLocationPickerModal({
    super.key,
    required this.initialLat,
    required this.initialLng,
  });

  static Future<LatLng?> show(
    BuildContext context, {
    required double initialLat,
    required double initialLng,
  }) {
    return showModalBottomSheet<LatLng>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PinLocationPickerModal(
        initialLat: initialLat,
        initialLng: initialLng,
      ),
    );
  }

  @override
  State<PinLocationPickerModal> createState() => _PinLocationPickerModalState();
}

class _PinLocationPickerModalState extends State<PinLocationPickerModal> {
  final MapController _mapCtrl = MapController();
  late LatLng _picked;
  bool _locating = false;

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    _picked = LatLng(widget.initialLat, widget.initialLng);
  }

  @override
  void dispose() {
    _mapCtrl.dispose();
    super.dispose();
  }

  Future<void> _useCurrentGps() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Izin GPS diperlukan untuk deteksi otomatis.'),
          ),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      final pt = LatLng(pos.latitude, pos.longitude);
      setState(() => _picked = pt);
      _mapCtrl.move(pt, 16.5);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengambil koordinat GPS: $e')),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.78;
    return SafeArea(
      child: SizedBox(
        height: h,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sesuaikan Titik Pin Lokasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Text(
                'Geser peta hingga crosshair tepat berada di depan lokasi kedai/roastery.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      FlutterMap(
                        mapController: _mapCtrl,
                        options: MapOptions(
                          initialCenter: _picked,
                          initialZoom: 15.5,
                          onPositionChanged: (pos, _) {
                            final c = pos.center;
                            if (c != null) {
                              setState(() => _picked = c);
                            }
                          },
                        ),
                        children: [
                          if (!_isTestEnv)
                            TileLayer(
                              urlTemplate:
                                  'https://mt{s}.google.com/vt/lyrs=m&hl=id&gl=ID&x={x}&y={y}&z={z}',
                              subdomains: const ['0', '1', '2', '3'],
                            ),
                        ],
                      ),
                      IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669).withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            size: 38,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_picked.latitude.toStringAsFixed(5)}, ${_picked.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _locating ? null : _useCurrentGps,
                    icon: const Icon(Icons.my_location_rounded, size: 17),
                    label: Text(
                      _locating ? 'Mencari GPS...' : 'Gunakan Lokasi GPS Saya',
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('pin_confirm_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                    ),
                    onPressed: () => Navigator.of(context).pop(_picked),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text('Gunakan Titik Ini'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
