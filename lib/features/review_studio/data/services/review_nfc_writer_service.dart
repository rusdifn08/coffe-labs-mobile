import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Structured NFC write outcome returned to the Studio UI.
enum NfcWriteOutcomeKind {
  written,
  unsupportedOrUnavailable,
  needsNativeBridge,
  failed,
}

class NfcWriteOutcome {
  final NfcWriteOutcomeKind kind;
  final String message;
  final Uint8List? ndefUriPayload;

  const NfcWriteOutcome({
    required this.kind,
    required this.message,
    this.ndefUriPayload,
  });
}

/// NFC Forum URI Record Type Definition (RTD `0x55`) encoder & hardware bridge.
///
/// Builds exact ISO/NFC Forum NDEF URI record bytes (`TNF=0x01`, Type=`'U'`,
/// URI identifier prefix byte `0x04` for `https://`, `0x03` for `http://`)
/// without requiring external native plugins that would break Shorebird OTA.
class ReviewNfcWriterService {
  static const MethodChannel _nativeChannel =
      MethodChannel('com.coffeelabs/nfc_ndef_writer');

  ReviewNfcWriterService._();

  /// Encodes a standard single-record NDEF message with Well-Known URI RTD `'U'`.
  static Uint8List encodeNdefUriRecord(Uri uri) {
    final full = uri.toString().trim();
    int prefixCode = 0x00;
    String remainder = full;

    if (full.startsWith('https://www.')) {
      prefixCode = 0x02;
      remainder = full.substring('https://www.'.length);
    } else if (full.startsWith('http://www.')) {
      prefixCode = 0x01;
      remainder = full.substring('http://www.'.length);
    } else if (full.startsWith('http://')) {
      prefixCode = 0x03;
      remainder = full.substring('http://'.length);
    } else if (full.startsWith('https://')) {
      prefixCode = 0x04;
      remainder = full.substring('https://'.length);
    }

    final textBytes = utf8.encode(remainder);
    final payloadLength = 1 + textBytes.length;
    final useShortRecord = payloadLength <= 255;

    // MB=1, ME=1, CF=0, SR=useShortRecord, IL=0, TNF=0x01 (NFC Forum well-known)
    final header = 0x80 | 0x40 | (useShortRecord ? 0x10 : 0x00) | 0x01;
    final out = BytesBuilder();
    out.addByte(header);
    out.addByte(0x01); // TYPE_LENGTH = 1 ('U')
    if (useShortRecord) {
      out.addByte(payloadLength);
    } else {
      out.addByte((payloadLength >> 24) & 0xFF);
      out.addByte((payloadLength >> 16) & 0xFF);
      out.addByte((payloadLength >> 8) & 0xFF);
      out.addByte(payloadLength & 0xFF);
    }
    out.addByte(0x55); // 'U'
    out.addByte(prefixCode);
    out.add(textBytes);
    return out.toBytes();
  }

  /// Hex preview helper for NTAG213/215/216 writer compatibility inspection.
  static String formatHexPreview(Uint8List bytes) {
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
  }

  /// Attempts hardware NDEF write if native bridge is present; gracefully
  /// reports structured status otherwise so the user can also copy the URI for
  /// NFC Tools / NXP TagWriter.
  static Future<NfcWriteOutcome> writeReviewUrlToTag(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme) {
      return const NfcWriteOutcome(
        kind: NfcWriteOutcomeKind.failed,
        message: 'URL ulasan belum valid untuk ditulis ke tag NFC.',
      );
    }

    final ndefBytes = encodeNdefUriRecord(uri);
    try {
      final supported =
          await _nativeChannel.invokeMethod<bool>('isSupported') ?? false;
      if (!supported) {
        return NfcWriteOutcome(
          kind: NfcWriteOutcomeKind.unsupportedOrUnavailable,
          message:
              'Hardware NFC tidak aktif/tersedia pada perangkat ini. Anda dapat menyalin URI NDEF untuk ditulis di perangkat lain.',
          ndefUriPayload: ndefBytes,
        );
      }
      final ok = await _nativeChannel.invokeMethod<bool>('writeNdefUri', {
            'uri': uri.toString(),
            'ndef_bytes': ndefBytes,
          }) ??
          false;
      if (ok) {
        return NfcWriteOutcome(
          kind: NfcWriteOutcomeKind.written,
          message: 'Kartu NFC berhasil diprogram dengan link Direct Review!',
          ndefUriPayload: ndefBytes,
        );
      }
      return NfcWriteOutcome(
        kind: NfcWriteOutcomeKind.failed,
        message: 'Penulisan kartu NFC dibatalkan atau kartu bergerak terlalu cepat.',
        ndefUriPayload: ndefBytes,
      );
    } on MissingPluginException {
      return NfcWriteOutcome(
        kind: NfcWriteOutcomeKind.needsNativeBridge,
        message:
            'Paket NDEF URI (${ndefBytes.length} byte) siap! Gunakan tombol "Salin Link untuk NFC Tools" lalu tulis ke kartu NTAG213/215/216.',
        ndefUriPayload: ndefBytes,
      );
    } catch (e) {
      return NfcWriteOutcome(
        kind: NfcWriteOutcomeKind.failed,
        message: 'Gagal memproses NFC: $e',
        ndefUriPayload: ndefBytes,
      );
    }
  }
}
