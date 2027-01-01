import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class CafeQrBundleExporter {
  CafeQrBundleExporter._();

  static Future<Uint8List> pngFromKey(GlobalKey repaintKey) async {
    final boundary =
        repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Pratinjau template belum siap.');
    }
    final image = await boundary.toImage(pixelRatio: 3.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) throw StateError('Gagal merender PNG template.');
    return byteData.buffer.asUint8List();
  }

  static Future<String> savePngToGallery(Uint8List bytes, String seatSlug) async {
    final safe = seatSlug.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/CaffeeLabs_QR_Bundle_$safe.png');
    await file.writeAsBytes(bytes, flush: true);
    try {
      await Gal.putImage(file.path, album: 'Caffee Labs');
    } catch (_) {}
    return file.path;
  }

  static Future<void> sharePng(Uint8List bytes, String cafeName) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/CaffeeLabs_QR_Bundle_${cafeName.replaceAll(' ', '_')}.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Template QR gabungan Caffee Labs',
      ),
    );
  }

  static Future<Uint8List> buildPdfBytes(Uint8List pngBytes) async {
    final doc = pw.Document();
    final image = pw.MemoryImage(pngBytes);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a6,
        margin: const pw.EdgeInsets.all(12),
        build: (_) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
      ),
    );
    return doc.save();
  }

  static Future<void> printPdf(Uint8List pdfBytes) async {
    await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
  }
}
