import 'dart:math' as math;
import 'package:image/image.dart' as img;

const String _base83Chars =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz#\$%*+,-.:;=?@[]^_{|}~';

String encodeBlurHash(
  img.Image source, {
  int componentX = 4,
  int componentY = 3,
}) {
  final thumb = img.copyResize(
    source,
    width: 32,
    height: 32,
    interpolation: img.Interpolation.average,
  );
  final width = thumb.width;
  final height = thumb.height;
  final factors = <List<double>>[];

  for (var j = 0; j < componentY; j++) {
    for (var i = 0; i < componentX; i++) {
      final norm = (i == 0 && j == 0) ? 1.0 : 2.0;
      double r = 0, g = 0, b = 0;
      for (var y = 0; y < height; y++) {
        final cosY = math.cos(math.pi * j * y / height);
        for (var x = 0; x < width; x++) {
          final basis = norm * math.cos(math.pi * i * x / width) * cosY;
          final px = thumb.getPixel(x, y);
          r += basis * _srgbToLinear(px.r.toInt());
          g += basis * _srgbToLinear(px.g.toInt());
          b += basis * _srgbToLinear(px.b.toInt());
        }
      }
      final scale = 1.0 / (width * height);
      factors.add([r * scale, g * scale, b * scale]);
    }
  }

  final dc = factors[0];
  final ac = factors.sublist(1);
  final sb = StringBuffer();
  final sizeFlag = (componentX - 1) + (componentY - 1) * 9;
  sb.write(_encodeBase83(sizeFlag, 1));

  double maxValue = 1.0;
  var quantMax = 0;
  if (ac.isNotEmpty) {
    var actualMax = 0.0;
    for (final c in ac) {
      for (final ch in c) {
        if (ch.abs() > actualMax) actualMax = ch.abs();
      }
    }
    quantMax = math.max(0, math.min(82, (actualMax * 166.0 - 0.5).floor()));
    maxValue = (quantMax + 1) / 166.0;
    sb.write(_encodeBase83(quantMax, 1));
  } else {
    sb.write(_encodeBase83(0, 1));
  }

  final dcInt = (_linearToSrgb(dc[0]) << 16) +
      (_linearToSrgb(dc[1]) << 8) +
      _linearToSrgb(dc[2]);
  sb.write(_encodeBase83(dcInt, 4));

  for (final c in ac) {
    final qr = _quantizeSigned(c[0] / maxValue);
    final qg = _quantizeSigned(c[1] / maxValue);
    final qb = _quantizeSigned(c[2] / maxValue);
    sb.write(_encodeBase83(qr * 361 + qg * 19 + qb, 2));
  }
  return sb.toString();
}

int _quantizeSigned(double val) {
  final sign = val < 0 ? -1.0 : 1.0;
  final v = sign * math.sqrt(val.abs());
  return math.max(0, math.min(18, (v * 9.0 + 9.5).floor()));
}

double _srgbToLinear(int value) {
  final v = value.clamp(0, 255) / 255.0;
  return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
}

int _linearToSrgb(double value) {
  final v = value.clamp(0.0, 1.0);
  final s = v <= 0.0031308
      ? v * 12.92
      : 1.055 * math.pow(v, 1 / 2.4).toDouble() - 0.055;
  return (s * 255.0 + 0.5).floor().clamp(0, 255);
}

String _encodeBase83(int value, int length) {
  final chars = List<String>.filled(length, '0');
  var rem = value;
  for (var i = length - 1; i >= 0; i--) {
    chars[i] = _base83Chars[rem % 83];
    rem ~/= 83;
  }
  return chars.join();
}
