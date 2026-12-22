import 'package:intl/intl.dart';
import '../../../models/business_pos_models.dart';

class ThermalReceiptData {
  final String storeName;
  final String storeAddress;
  final String storeLogoType;
  final String storeCustomLogoUrl;
  final String orderNumber;
  final DateTime orderTime;
  final String cashierName;
  final String shiftName;
  final String customerName;
  final List<PosCartItem> items;
  final int subtotal;
  final int discount;
  final int tax;
  final int serviceCharge;
  final double taxPercent;
  final double servicePercent;
  final int grandTotal;
  final String paymentMethod;
  final String? footerNote;
  final String? liveBrewUrl;

  const ThermalReceiptData({
    required this.storeName,
    required this.storeAddress,
    this.storeLogoType = 'flame_bean',
    this.storeCustomLogoUrl = '',
    required this.orderNumber,
    required this.orderTime,
    required this.cashierName,
    this.shiftName = '',
    required this.customerName,
    required this.items,
    required this.subtotal,
    this.discount = 0,
    this.tax = 0,
    this.serviceCharge = 0,
    this.taxPercent = 0,
    this.servicePercent = 0,
    required this.grandTotal,
    required this.paymentMethod,
    this.footerNote,
    this.liveBrewUrl,
  });
}

class ThermalReceiptService {
  ThermalReceiptService._();

  static String formatCurrency(int amount) {
    final abs = amount.abs();
    final s = abs.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
    return amount < 0 ? '-Rp $s' : 'Rp $s';
  }

  static String _formatPct(double pct) {
    return pct == pct.roundToDouble()
        ? pct.toStringAsFixed(0)
        : pct.toStringAsFixed(1);
  }

  /// Membuat teks struk standar 58mm (32 karakter per baris) tanpa terpotong di tengah kata
  static String generate58mmPlainText(ThermalReceiptData data) {
    const int width = 32;
    final timeStr = DateFormat('dd/MM/yy HH:mm').format(data.orderTime);
    final buffer = StringBuffer();

    // 1. Header (Centered, Word-Wrapped)
    for (final line in _wrapCentered(data.storeName.toUpperCase(), width)) {
      buffer.writeln(line);
    }
    if (data.storeAddress.trim().isNotEmpty) {
      for (final line in _wrapCentered(data.storeAddress.trim(), width)) {
        buffer.writeln(line);
      }
    }
    for (final line in _wrapCentered('Caffee Labs Certified', width)) {
      buffer.writeln(line);
    }
    buffer.writeln(_divider('=', width));

    // 2. Metadata Transaksi (Rapi & Sejajar)
    buffer.writeln(_twoColumn('No Order', data.orderNumber, width));
    buffer.writeln(_twoColumn('Waktu', timeStr, width));
    buffer.writeln(_twoColumn('Barista', data.cashierName, width));
    if (data.shiftName.trim().isNotEmpty) {
      buffer.writeln(_twoColumn('Shift', data.shiftName.trim(), width));
    }
    buffer.writeln(_twoColumn('Pelanggan', data.customerName, width));
    buffer.writeln(_divider('-', width));

    // 3. Line Items
    for (final item in data.items) {
      for (final nameLine in _wrapLines(item.menuItem.name, width)) {
        buffer.writeln(nameLine);
      }
      final qtyPrice =
          '${item.quantity}x ${formatCurrency(item.menuItem.priceCents)}';
      final total = formatCurrency(item.totalPrice);
      buffer.writeln(_twoColumn('  $qtyPrice', total, width));

      if (item.modifiers.isNotEmpty) {
        for (final entry in item.modifiers.entries) {
          for (final modLine
              in _wrapLines('   + ${entry.key}: ${entry.value}', width)) {
            buffer.writeln(modLine);
          }
        }
      }
    }

    buffer.writeln(_divider('-', width));

    // 4. Perhitungan Finansial
    buffer.writeln(_twoColumn('Subtotal', formatCurrency(data.subtotal), width));
    if (data.discount > 0) {
      buffer.writeln(
        _twoColumn('Diskon', '-${formatCurrency(data.discount)}', width),
      );
    }
    if (data.tax > 0) {
      final taxLabel = data.taxPercent > 0
          ? 'PB1 (${_formatPct(data.taxPercent)}%)'
          : 'PB1 / Pajak';
      buffer.writeln(_twoColumn(taxLabel, formatCurrency(data.tax), width));
    }
    if (data.serviceCharge > 0) {
      final svcLabel = data.servicePercent > 0
          ? 'Service (${_formatPct(data.servicePercent)}%)'
          : 'Service';
      buffer.writeln(
        _twoColumn(svcLabel, formatCurrency(data.serviceCharge), width),
      );
    }
    buffer.writeln(_divider('=', width));
    buffer.writeln(
      _twoColumn('TOTAL BAYAR', formatCurrency(data.grandTotal), width),
    );
    buffer.writeln(_twoColumn('Pembayaran', data.paymentMethod, width));
    buffer.writeln(_divider('=', width));

    // 5. Footer & Catatan Seduh Barista (Word-Wrapped)
    buffer.writeln();
    final footerText = (data.footerNote?.trim().isNotEmpty ?? false)
        ? data.footerNote!.trim()
        : 'Terima kasih telah menikmati kopi kami!';
    for (final paragraph in footerText.split('\n')) {
      for (final line in _wrapCentered(paragraph, width)) {
        buffer.writeln(line);
      }
    }
    for (final line in _wrapCentered('Diseduh dengan Rasio Presisi', width)) {
      buffer.writeln(line);
    }
    if (data.liveBrewUrl != null && data.liveBrewUrl!.isNotEmpty) {
      buffer.writeln(_divider('-', width));
      for (final line in _wrapCentered('LACAK SEDUH LIVE:', width)) {
        buffer.writeln(line);
      }
      buffer.writeln(data.liveBrewUrl);
    }
    for (final line in _wrapCentered('Powered by Caffee Labs POS', width)) {
      buffer.writeln(line);
    }
    buffer.writeln();
    buffer.writeln();

    return buffer.toString();
  }

  static List<String> _wrapLines(String text, int width) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return const [];
    final words = cleaned.split(RegExp(r'\s+'));
    final lines = <String>[];
    var current = StringBuffer();

    for (final word in words) {
      if (word.length > width) {
        if (current.isNotEmpty) {
          lines.add(current.toString());
          current = StringBuffer();
        }
        for (var i = 0; i < word.length; i += width) {
          final end = (i + width) < word.length ? i + width : word.length;
          lines.add(word.substring(i, end));
        }
        continue;
      }
      if (current.isEmpty) {
        current.write(word);
      } else if (current.length + 1 + word.length <= width) {
        current.write(' $word');
      } else {
        lines.add(current.toString());
        current = StringBuffer(word);
      }
    }
    if (current.isNotEmpty) {
      lines.add(current.toString());
    }
    return lines;
  }

  static List<String> _wrapCentered(String text, int width) {
    final wrapped = _wrapLines(text, width);
    return wrapped.map((line) {
      if (line.length >= width) return line;
      final leftPad = (width - line.length) ~/ 2;
      final rightPad = width - line.length - leftPad;
      return '${' ' * leftPad}$line${' ' * rightPad}';
    }).toList();
  }

  static String _twoColumn(String left, String right, int width) {
    final cleanRight = right.length > width - 6
        ? right.substring(0, width - 6)
        : right;
    final maxLeft = (width - cleanRight.length - 1).clamp(4, width);
    final cleanLeft = left.length > maxLeft
        ? '${left.substring(0, maxLeft - 1)}…'
        : left;
    final availableSpace = width - cleanLeft.length - cleanRight.length;
    if (availableSpace <= 0) {
      return '$cleanLeft $cleanRight';
    }
    return '$cleanLeft${' ' * availableSpace}$cleanRight';
  }

  static String _divider(String char, int width) {
    return char * width;
  }
}
