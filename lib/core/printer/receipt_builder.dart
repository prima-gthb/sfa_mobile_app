import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import 'receipt_data.dart';

const _receiptCharMap = <int, String>{
  0x00A0: ' ',
  0x00AB: '"',
  0x00BB: '"',
  0x2010: '-',
  0x2011: '-',
  0x2012: '-',
  0x2013: '-',
  0x2014: '-',
  0x2015: '-',
  0x2018: "'",
  0x2019: "'",
  0x201A: "'",
  0x201B: "'",
  0x201C: '"',
  0x201D: '"',
  0x201E: '"',
  0x201F: '"',
  0x2022: '.',
  0x2026: '...',
  0x2032: "'",
  0x2033: '"',
  0x2212: '-',
};

String sanitizeReceiptText(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final mapped = _receiptCharMap[rune];
    if (mapped != null) {
      buffer.write(mapped);
    } else if ((rune >= 0x20 && rune <= 0x7E) ||
        (rune >= 0xA0 && rune <= 0xFF)) {
      buffer.writeCharCode(rune);
    } else {
      buffer.write('?');
    }
  }
  return buffer.toString();
}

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
      sanitizeReceiptText(lines[i]),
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
