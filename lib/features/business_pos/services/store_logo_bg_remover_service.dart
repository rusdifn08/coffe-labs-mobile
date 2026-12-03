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

  /// Menghapus latar belakang menggunakan BFS flood-fill dari tepi luar gambar.
  /// Dengan flood-fill dari tepi, bagian putih/warna di dalam logo tidak ikut hilang.
  static bool _floodFillRemoveBackground(
    img.Image image, {
    required int tolerance,
  }) {
    final w = image.width;
    final h = image.height;
    if (w < 4 || h < 4) return false;

    final borderSamples = <(int r, int g, int b)>[];
    void samplePixel(int x, int y) {
      final p = image.getPixel(x, y);
      if (p.a > 24) {
        borderSamples.add((p.r.toInt(), p.g.toInt(), p.b.toInt()));
      }
    }

    for (var x = 0; x < w; x += math.max(1, w ~/ 24)) {
      samplePixel(x, 0);
      samplePixel(x, h - 1);
    }
    for (var y = 0; y < h; y += math.max(1, h ~/ 24)) {
      samplePixel(0, y);
      samplePixel(w - 1, y);
    }

    if (borderSamples.isEmpty) {
      // Gambar sudah memiliki latar transparan di sekeliling tepi.
      return false;
    }

    // Ambil warna latar dominan menggunakan median per kanal agar tahan outlier tepi.
    final rs = borderSamples.map((e) => e.$1).toList()..sort();
    final gs = borderSamples.map((e) => e.$2).toList()..sort();
    final bs = borderSamples.map((e) => e.$3).toList()..sort();
    final mid = borderSamples.length ~/ 2;
    final bgR = rs[mid];
    final bgG = gs[mid];
    final bgB = bs[mid];

    final hardTol = tolerance.toDouble();
    final softTol = hardTol + 24.0;
    final hardTolSq = hardTol * hardTol;
    final softTolSq = softTol * softTol;

    double colorDistSq(int r, int g, int b) {
      final dr = (r - bgR).toDouble();
      final dg = (g - bgG).toDouble();
      final db = (b - bgB).toDouble();
      // Euclidean RGB (max ~441^2), normalisasi ke skala ~0..255 untuk sensitivitas intuitif
      return (dr * dr + dg * dg + db * db) / 2.2;
    }

    final visited = Uint8List(w * h);
    final queue = Queue<int>();

    void tryEnqueue(int x, int y) {
      final idx = y * w + x;
      if (visited[idx] != 0) return;
      final p = image.getPixel(x, y);
      if (p.a <= 12) {
        visited[idx] = 1;
        queue.add(idx);
        return;
      }
      final dSq = colorDistSq(p.r.toInt(), p.g.toInt(), p.b.toInt());
      if (dSq <= softTolSq) {
        visited[idx] = 1;
        queue.add(idx);
      }
    }

    for (var x = 0; x < w; x++) {
      tryEnqueue(x, 0);
      tryEnqueue(x, h - 1);
    }
    for (var y = 1; y < h - 1; y++) {
      tryEnqueue(0, y);
      tryEnqueue(w - 1, y);
    }

    var changedCount = 0;
    while (queue.isNotEmpty) {
      final idx = queue.removeFirst();
      final x = idx % w;
      final y = idx ~/ w;
      final p = image.getPixel(x, y);

      if (p.a > 12) {
        final dSq = colorDistSq(p.r.toInt(), p.g.toInt(), p.b.toInt());
        if (dSq <= hardTolSq) {
          image.setPixelRgba(x, y, p.r.toInt(), p.g.toInt(), p.b.toInt(), 0);
          changedCount++;
        } else {
          final dist = math.sqrt(dSq);
          final factor = ((dist - hardTol) / (softTol - hardTol)).clamp(0.0, 1.0);
          final newAlpha = (p.a.toInt() * factor * factor).round().clamp(0, 255);
          image.setPixelRgba(x, y, p.r.toInt(), p.g.toInt(), p.b.toInt(), newAlpha);
          changedCount++;
        }
      }

      if (x > 0) tryEnqueue(x - 1, y);
      if (x + 1 < w) tryEnqueue(x + 1, y);
      if (y > 0) tryEnqueue(x, y - 1);
      if (y + 1 < h) tryEnqueue(x, y + 1);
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
