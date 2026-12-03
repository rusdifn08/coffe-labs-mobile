import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ProcessedLogoResult {
  final Uint8List pngBytes;
  final String dataUri;
  final int width;
  final int height;
  final bool backgroundRemoved;

  const ProcessedLogoResult({
    required this.pngBytes,
    required this.dataUri,
    required this.width,
    required this.height,
    required this.backgroundRemoved,
  });
}

class _LogoProcessRequest {
  final Uint8List sourceBytes;
  final bool removeBackground;
  final int tolerance;
  final int maxDimension;

  const _LogoProcessRequest({
    required this.sourceBytes,
    required this.removeBackground,
    required this.tolerance,
    required this.maxDimension,
  });
}

class _LogoProcessResponse {
  final Uint8List pngBytes;
  final int width;
  final int height;
  final bool backgroundRemoved;

  const _LogoProcessResponse({
    required this.pngBytes,
    required this.width,
    required this.height,
    required this.backgroundRemoved,
  });
}

/// Mesin pemrosesan & penghapus latar belakang (background remover) untuk foto/logo toko.
/// Berjalan di Isolate terpisah agar UI tetap responsif dan menghasilkan PNG RGBA
/// berlatar transparan siap pakai di Sidebar, Header Home, Kasir, dan Struk Termal.
class StoreLogoBgRemoverService {
  StoreLogoBgRemoverService._();

  static Future<ProcessedLogoResult> processLogoBytes(
    Uint8List sourceBytes, {
    bool removeBackground = true,
    int tolerance = 42,
    int maxDimension = 360,
  }) async {
    final res = await compute(
      _processLogoIsolate,
      _LogoProcessRequest(
        sourceBytes: sourceBytes,
        removeBackground: removeBackground,
        tolerance: tolerance.clamp(10, 120),
        maxDimension: maxDimension.clamp(128, 720),
      ),
    );
    final uri = 'data:image/png;base64,${base64Encode(res.pngBytes)}';
    return ProcessedLogoResult(
      pngBytes: res.pngBytes,
      dataUri: uri,
      width: res.width,
      height: res.height,
      backgroundRemoved: res.backgroundRemoved,
    );
  }

  static _LogoProcessResponse _processLogoIsolate(_LogoProcessRequest req) {
    final decoded = img.decodeImage(req.sourceBytes);
    if (decoded == null) {
      throw const FormatException('Format gambar tidak dapat dibaca.');
    }

    var working = decoded.numChannels == 4
        ? decoded
        : decoded.convert(numChannels: 4);

    final maxSide = math.max(working.width, working.height);
    if (maxSide > req.maxDimension) {
      if (working.width >= working.height) {
        working = img.copyResize(
          working,
          width: req.maxDimension,
          interpolation: img.Interpolation.average,
        );
      } else {
        working = img.copyResize(
          working,
          height: req.maxDimension,
          interpolation: img.Interpolation.average,
        );
      }
    }

    var removedBg = false;
    if (req.removeBackground) {
      removedBg = _floodFillRemoveBackground(working, tolerance: req.tolerance);
    }

    final trimmed = _trimAndCenterSquare(working);
    final png = Uint8List.fromList(img.encodePng(trimmed, level: 6));

    return _LogoProcessResponse(
      pngBytes: png,
      width: trimmed.width,
      height: trimmed.height,
      backgroundRemoved: removedBg,
    );
  }

  /// Menghapus latar belakang segala warna (putih, hitam, merah, biru, gradien)
  /// menggunakan multi-cluster edge sampling, jarak warna perseptual,
  /// two-pass outer-frame peeling, dan edge color decontamination (anti-halo).
  static bool _floodFillRemoveBackground(
    img.Image image, {
    required int tolerance,
  }) {
    final w = image.width;
    final h = image.height;
    if (w < 4 || h < 4) return false;

    double perceptualDist(int r, int g, int b, int bgR, int bgG, int bgB) {
      final rMean = (r + bgR) * 0.5;
      final dr = (r - bgR).toDouble();
      final dg = (g - bgG).toDouble();
      final db = (b - bgB).toDouble();
      final rawSq = (2.0 + rMean / 256.0) * dr * dr +
          4.0 * dg * dg +
          (2.0 + (255.0 - rMean) / 256.0) * db * db;
      return math.sqrt(rawSq) * 0.36;
    }

    // Ekstrak klaster warna latar dominan dari perimeter terluar (termasuk piksel
    // tepi ber-alpha bila gambar punya margin transparan tipis).
    final borderSamples = <(int r, int g, int b)>[];
    void sampleFirstOpaqueAlongRay(int startX, int startY, int dx, int dy, int steps) {
      var x = startX;
      var y = startY;
      for (var s = 0; s < steps; s++) {
        if (x < 0 || x >= w || y < 0 || y >= h) break;
        final p = image.getPixel(x, y);
        if (p.a > 24) {
          borderSamples.add((p.r.toInt(), p.g.toInt(), p.b.toInt()));
          return;
        }
        x += dx;
        y += dy;
      }
    }

    final stepX = math.max(1, w ~/ 32);
    final stepY = math.max(1, h ~/ 32);
    final maxRayX = math.max(4, w ~/ 6);
    final maxRayY = math.max(4, h ~/ 6);
    for (var x = 0; x < w; x += stepX) {
      sampleFirstOpaqueAlongRay(x, 0, 0, 1, maxRayY);
      sampleFirstOpaqueAlongRay(x, h - 1, 0, -1, maxRayY);
    }
    for (var y = 0; y < h; y += stepY) {
      sampleFirstOpaqueAlongRay(0, y, 1, 0, maxRayX);
      sampleFirstOpaqueAlongRay(w - 1, y, -1, 0, maxRayX);
    }

    if (borderSamples.isEmpty) {
      return false;
    }

    List<(int r, int g, int b)> extractClusters(
      List<(int r, int g, int b)> samples, {
      int maxClusters = 3,
      double minShare = 0.12,
    }) {
      if (samples.isEmpty) return const [];
      final buckets = <int, List<(int r, int g, int b)>>{};
      for (final s in samples) {
        final key = ((s.$1 >> 4) << 8) | ((s.$2 >> 4) << 4) | (s.$3 >> 4);
        buckets.putIfAbsent(key, () => []).add(s);
      }
      final sorted = buckets.entries.toList()
        ..sort((a, b) => b.value.length.compareTo(a.value.length));
      final out = <(int r, int g, int b)>[];
      final minCount = math.max(1, (samples.length * minShare).round());
      for (final entry in sorted) {
        if (out.isNotEmpty && entry.value.length < minCount) break;
        var sumR = 0, sumG = 0, sumB = 0;
        for (final c in entry.value) {
          sumR += c.$1;
          sumG += c.$2;
          sumB += c.$3;
        }
        final len = entry.value.length;
        final cand = (sumR ~/ len, sumG ~/ len, sumB ~/ len);
        final alreadyNear = out.any(
          (e) => perceptualDist(cand.$1, cand.$2, cand.$3, e.$1, e.$2, e.$3) < 22.0,
        );
        if (!alreadyNear) {
          out.add(cand);
          if (out.length >= maxClusters) break;
        }
      }
      return out;
    }

    final hardTol = tolerance.toDouble();
    final softTol = hardTol + 22.0;

    (double dist, (int r, int g, int b) cluster) nearestCluster(
      int r,
      int g,
      int b,
      List<(int r, int g, int b)> clusters,
    ) {
      var bestDist = double.infinity;
      var best = clusters.first;
      for (final cl in clusters) {
        final d = perceptualDist(r, g, b, cl.$1, cl.$2, cl.$3);
        if (d < bestDist) {
          bestDist = d;
          best = cl;
        }
      }
      return (bestDist, best);
    }

    int runBfsPass(
      List<(int r, int g, int b)> clusters,
      List<int> seeds,
    ) {
      if (clusters.isEmpty || seeds.isEmpty) return 0;
      final visited = Uint8List(w * h);
      final queue = Queue<int>();
      var changed = 0;

      for (final idx in seeds) {
        if (visited[idx] != 0) continue;
        final x = idx % w;
        final y = idx ~/ w;
        final p = image.getPixel(x, y);
        if (p.a <= 14) {
          visited[idx] = 1;
          queue.add(idx);
          continue;
        }
        final nearest = nearestCluster(
          p.r.toInt(),
          p.g.toInt(),
          p.b.toInt(),
          clusters,
        );
        if (nearest.$1 <= softTol) {
          visited[idx] = 1;
          queue.add(idx);
        }
      }

      const dirs = [
        (-1, 0),
        (1, 0),
        (0, -1),
        (0, 1),
        (-1, -1),
        (1, -1),
        (-1, 1),
        (1, 1),
      ];

      while (queue.isNotEmpty) {
        final idx = queue.removeFirst();
        final x = idx % w;
        final y = idx ~/ w;
        final p = image.getPixel(x, y);
        final pr = p.r.toInt();
        final pg = p.g.toInt();
        final pb = p.b.toInt();

        var isBgPixel = p.a <= 14;
        var matchedCluster = clusters.first;

        if (!isBgPixel) {
          final nearest = nearestCluster(pr, pg, pb, clusters);
          final dist = nearest.$1;
          matchedCluster = nearest.$2;
          if (dist <= hardTol) {
            image.setPixelRgba(x, y, pr, pg, pb, 0);
            changed++;
            isBgPixel = true;
          } else if (dist <= softTol) {
            final factor =
                ((dist - hardTol) / (softTol - hardTol)).clamp(0.0, 1.0);
            final newAlpha = (p.a.toInt() * factor * factor).round().clamp(0, 255);
            // Dekontaminasi warna tepi agar halo warna latar tersamar mulus
            final safeA = math.max(0.18, factor);
            final cleanR = ((pr - (1.0 - safeA) * matchedCluster.$1) / safeA)
                .round()
                .clamp(0, 255);
            final cleanG = ((pg - (1.0 - safeA) * matchedCluster.$2) / safeA)
                .round()
                .clamp(0, 255);
            final cleanB = ((pb - (1.0 - safeA) * matchedCluster.$3) / safeA)
                .round()
                .clamp(0, 255);
            image.setPixelRgba(x, y, cleanR, cleanG, cleanB, newAlpha);
            changed++;
          }
        }

        if (isBgPixel || p.a <= 14) {
          for (final d in dirs) {
            final nx = x + d.$1;
            final ny = y + d.$2;
            if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
            final nIdx = ny * w + nx;
            if (visited[nIdx] != 0) continue;
            final np = image.getPixel(nx, ny);
            if (np.a <= 14) {
              visited[nIdx] = 1;
              queue.add(nIdx);
              continue;
            }
            final nDist = nearestCluster(
              np.r.toInt(),
              np.g.toInt(),
              np.b.toInt(),
              clusters,
            ).$1;
            final gradStep =
                perceptualDist(pr, pg, pb, np.r.toInt(), np.g.toInt(), np.b.toInt());
            if (nDist <= softTol ||
                (nDist <= hardTol * 1.35 && gradStep <= hardTol * 0.35)) {
              visited[nIdx] = 1;
              queue.add(nIdx);
            }
          }
        }
      }
      return changed;
    }

    // Pass 1: Banjiri latar dari seluruh sisi terluar kanvas
    final borderClusters = extractClusters(borderSamples);
    final edgeSeeds = <int>[];
    for (var x = 0; x < w; x++) {
      edgeSeeds.add(x);
      edgeSeeds.add((h - 1) * w + x);
    }
    for (var y = 1; y < h - 1; y++) {
      edgeSeeds.add(y * w);
      edgeSeeds.add(y * w + (w - 1));
    }
    var changedCount = runBfsPass(borderClusters, edgeSeeds);

    // Pass 2: Jika logo memiliki bingkai luar berbeda (misal stiker berpinggiran
    // putih/transparan membingkai kartu berwarna solid merah/biru/hitam), deteksi
    // lapisan batas baru dan kupas backdrop luar kedua tersebut.
    final exposedSamples = <(int r, int g, int b)>[];
    final exposedSeeds = <int>[];
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final idx = y * w + x;
        final p = image.getPixel(x, y);
        if (p.a <= 140) continue;
        final touchesBg = image.getPixel(x - 1, y).a <= 24 ||
            image.getPixel(x + 1, y).a <= 24 ||
            image.getPixel(x, y - 1).a <= 24 ||
            image.getPixel(x, y + 1).a <= 24;
        if (touchesBg) {
          exposedSamples.add((p.r.toInt(), p.g.toInt(), p.b.toInt()));
          exposedSeeds.add(idx);
        }
      }
    }

    if (changedCount < (w * h * 0.28) && exposedSamples.length >= 16) {
      final ringClusters =
          extractClusters(exposedSamples, maxClusters: 2, minShare: 0.55);
      if (ringClusters.isNotEmpty) {
        final primaryRing = ringClusters.first;
        var nearPrimary = 0;
        for (final s in exposedSamples) {
          if (perceptualDist(
                s.$1,
                s.$2,
                s.$3,
                primaryRing.$1,
                primaryRing.$2,
                primaryRing.$3,
              ) <=
              hardTol) {
            nearPrimary++;
          }
        }
        if (nearPrimary / exposedSamples.length >= 0.62) {
          changedCount += runBfsPass([primaryRing], exposedSeeds);
        }
      }
    }

    // Pass 3: Bersihkan rongga tertutup internal bila warna latar dominan bersifat
    // kromatik kuat (bukan putih/abu-abu yang berisiko memakan huruf putih logo).
    if (borderClusters.isNotEmpty) {
      final dom = borderClusters.first;
      final maxC = math.max(dom.$1, math.max(dom.$2, dom.$3));
      final minC = math.min(dom.$1, math.min(dom.$2, dom.$3));
      final chroma = maxC - minC;
      final tightHoleTol = hardTol * 0.55;
      if (chroma >= 45 && changedCount > 0) {
        for (var y = 1; y < h - 1; y++) {
          for (var x = 1; x < w - 1; x++) {
            final p = image.getPixel(x, y);
            if (p.a <= 24) continue;
            if (perceptualDist(
                  p.r.toInt(),
                  p.g.toInt(),
                  p.b.toInt(),
                  dom.$1,
                  dom.$2,
                  dom.$3,
                ) <=
                tightHoleTol) {
              image.setPixelRgba(x, y, p.r.toInt(), p.g.toInt(), p.b.toInt(), 0);
              changedCount++;
            }
          }
        }
      }
    }

    return changedCount > 0;
  }

  /// Memotong ruang kosong berlebih dan menempatkan objek di tengah kanvas persegi 1:1.
  static img.Image _trimAndCenterSquare(img.Image src) {
    final w = src.width;
    final h = src.height;
    var minX = w;
    var minY = h;
    var maxX = -1;
    var maxY = -1;

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (src.getPixel(x, y).a > 14) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (maxX < minX || maxY < minY) {
      return src;
    }

    final cropW = maxX - minX + 1;
    final cropH = maxY - minY + 1;
    final cropped = img.copyCrop(
      src,
      x: minX,
      y: minY,
      width: cropW,
      height: cropH,
    );

    final contentMax = math.max(cropW, cropH);
    final pad = math.max(8, (contentMax * 0.08).round());
    final side = contentMax + pad * 2;
    final canvas = img.Image(width: side, height: side, numChannels: 4);

    final dstX = (side - cropW) ~/ 2;
    final dstY = (side - cropH) ~/ 2;
    img.compositeImage(canvas, cropped, dstX: dstX, dstY: dstY);
    return canvas;
  }
}
