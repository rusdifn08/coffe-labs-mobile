import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../domain/review_studio_models.dart';

class ReviewThermalPrinterService {
  ReviewThermalPrinterService._();

  static Future<List<BluetoothInfo>> loadPairedPrinters() async {
    final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
    if (!granted) return const [];
    final enabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (!enabled) return const [];
    return PrintBluetoothThermal.pairedBluetooths;
  }

  static Future<bool> printReviewQrSlip({
    required String macAddress,
    required ReviewStudioCardConfig config,
    bool paper80mm = false,
  }) async {
    final connected =
        await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
    if (!connected) return false;

    final profile = await CapabilityProfile.load();
    final generator =
        Generator(paper80mm ? PaperSize.mm80 : PaperSize.mm58, profile);

    final bytes = <int>[];
    bytes.addAll(generator.text(
      config.cafeDisplayName.toUpperCase(),
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size1,
      ),
    ));
    bytes.addAll(generator.text(
      'BANTU KAMI DENGAN',
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.text(
      'GOOGLE REVIEW * * * * *',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.qrcode(
      config.activeQrUrl,
      align: PosAlign.center,
      size: paper80mm ? QRSize.size7 : QRSize.size6,
      cor: QRCorrection.H,
    ));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.text(
      config.ctaScanText.isEmpty ? 'SCAN QR CODE' : config.ctaScanText,
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    if (config.showSerialNumber) {
      bytes.addAll(generator.text(
        config.serialNumber,
        styles: const PosStyles(align: PosAlign.center),
      ));
    }
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());

    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
