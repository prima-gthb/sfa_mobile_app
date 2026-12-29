import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import 'receipt_data.dart';

Future<List<int>> buildEscPosReceipt(
  ReceiptData data, {
  PaperSize paperSize = PaperSize.mm58,
}) async {
  final profile = await CapabilityProfile.load();
  final generator = Generator(paperSize, profile);
  final width = paperSize == PaperSize.mm58 ? 32 : 48;
  var bytes = <int>[];
  final lines = data.previewLines(width: width);
  for (var i = 0; i < lines.length; i++) {
    final isTitle = i == 0;
    bytes += generator.text(
      lines[i],
      styles: PosStyles(
        align: isTitle ? PosAlign.center : PosAlign.left,
        bold: isTitle,
        height: isTitle ? PosTextSize.size2 : PosTextSize.size1,
        width: isTitle ? PosTextSize.size2 : PosTextSize.size1,
      ),
      linesAfter: 0,
    );
  }
  bytes += generator.feed(2);
  bytes += generator.cut();
  return bytes;
}
