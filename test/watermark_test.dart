import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sfa_mobile/core/media/photo_service.dart';

void main() {
  test('WatermarkInfo menyusun baris waktu, lokasi, dan outlet', () {
    final info = WatermarkInfo(
      kind: 'CHECK-IN',
      outletName: 'Toko Makmur',
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 12.4,
      time: DateTime(2026, 1, 5, 8, 30, 15),
    );
    final lines = info.toLines();
    expect(lines.first, 'CHECK-IN');
    expect(lines[1], 'Toko Makmur');
    expect(lines[2], '-6.200000, 106.800000 (±12 m)');
    expect(lines[3], '05/01/2026 08:30:15');
  });

  test('addWatermarkToJpeg menambahkan watermark dan menjaga ukuran maksimum', () {
    final source = img.Image(width: 1600, height: 1200);
    img.fill(source, color: img.ColorRgb8(40, 80, 120));
    final input = Uint8List.fromList(img.encodeJpg(source, quality: 90));

    final output = addWatermarkToJpeg(input, ['CHECK-IN', 'Toko Makmur'], maxWidth: 800);

    final decoded = img.decodeJpg(output);
    expect(decoded, isNotNull);
    expect(decoded!.width, 800);
    expect(decoded.height, 600);
    expect(output, isNot(equals(input)));
  });

  test('addWatermarkToJpeg mengembalikan data asli bila bukan gambar valid', () {
    final invalid = Uint8List.fromList([1, 2, 3, 4]);
    expect(addWatermarkToJpeg(invalid, ['X']), same(invalid));
  });
}
