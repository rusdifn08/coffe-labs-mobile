import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/seller_store_models.dart';
import 'blurhash_encoder.dart';

class AdaptivePhotoCompressorService {
  AdaptivePhotoCompressorService._();

  static Future<CompressedMediaResult> compressFile(
    File file,
    SellerAssetBudget budget,
  ) async {
    final raw = await file.readAsBytes();
    return compressBytes(raw, budget);
  }

  static Future<CompressedMediaResult> compressBytes(
    Uint8List rawBytes,
    SellerAssetBudget budget,
  ) async {
    return Isolate.run(() => _compressSync(rawBytes, budget));
  }

  static CompressedMediaResult _compressSync(
    Uint8List rawBytes,
    SellerAssetBudget budget,
  ) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      throw StateError('Format gambar tidak dapat didekode.');
    }

    // 1. Center-crop to locked aspect ratio (1:1 or 2:1)
    final targetRatio = budget.aspectRatio;
    final srcRatio = decoded.width / decoded.height;
    int cropW = decoded.width;
    int cropH = decoded.height;
    int cropX = 0;
    int cropY = 0;
    if (srcRatio > targetRatio) {
      cropW = math.max(1, (decoded.height * targetRatio).round());
      cropX = math.max(0, (decoded.width - cropW) ~/ 2);
    } else if (srcRatio < targetRatio) {
      cropH = math.max(1, (decoded.width / targetRatio).round());
      cropY = math.max(0, (decoded.height - cropH) ~/ 2);
    }
    var working = img.copyCrop(
      decoded,
      x: cropX,
      y: cropY,
      width: cropW,
      height: cropH,
    );

    // 2. Strip EXIF/ICC metadata & flatten alpha to RGB 3-channel
    working = working.convert(
      format: img.Format.uint8,
      numChannels: 3,
      noAnimation: true,
    );
    if (working.hasExif) working.exif.clear();
    working.iccProfile = null;

    // 3. Downscale to studio ceiling
    final initialScale = math.min(
      1.0,
      math.min(budget.maxWidth / working.width, budget.maxHeight / working.height),
    );
    if (initialScale < 1.0) {
      working = img.copyResize(
        working,
        width: math.max(16, (working.width * initialScale).round()),
        height: math.max(16, (working.height * initialScale).round()),
        interpolation: img.Interpolation.linear,
      );
      if (working.hasExif) working.exif.clear();
      working.iccProfile = null;
    }

    // 4. Binary-Search Adaptive Quality Loop for strict byte ceiling
    final blurHash = encodeBlurHash(working);
    Uint8List? bestBytes;
    var bestW = working.width;
    var bestH = working.height;

    final res = _encodeWithinBudget(working, budget.targetMaxBytes);
    if (res != null) {
      bestBytes = res;
    } else {
      var scaled = working;
      for (var round = 0; round < 5; round++) {
        scaled = img.copyResize(
          scaled,
          width: math.max(64, (scaled.width * 0.82).round()),
          height: math.max(64, (scaled.height * 0.82).round()),
          interpolation: img.Interpolation.linear,
        );
        scaled.iccProfile = null;
        if (scaled.hasExif) scaled.exif.clear();
        final candidate = _encodeWebP(scaled, round >= 2 ? 42 : 56);
        bestBytes = candidate;
        bestW = scaled.width;
        bestH = scaled.height;
        if (candidate.length <= budget.targetMaxBytes) {
          break;
        }
      }
    }

    final finalBytes = bestBytes ?? _encodeWebP(working, 52);
    return CompressedMediaResult(
      webpBytes: finalBytes,
      originalSizeBytes: rawBytes.length,
      compressedSizeBytes: finalBytes.length,
      blurHash: blurHash,
      width: bestW,
      height: bestH,
    );
  }

  static Uint8List? _encodeWithinBudget(img.Image image, int maxBytes) {
    final first = _encodeWebP(image, 76);
    if (first.length <= maxBytes) return first;

    var low = 48;
    var high = 75;
    Uint8List? best;
    for (var i = 0; i < 3; i++) {
      final mid = (low + high) ~/ 2;
      final candidate = _encodeWebP(image, mid);
      if (candidate.length <= maxBytes) {
        best = candidate;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return best;
  }

  static Uint8List _encodeWebP(img.Image image, int quality) {
    final encoder = img.WebPEncoder(
      lossless: false,
      quality: quality.clamp(10, 95),
      method: 2,
    );
    return encoder.encode(image);
  }
}
