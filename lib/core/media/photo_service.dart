import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class WatermarkInfo {
  const WatermarkInfo({
    required this.kind,
    required this.outletName,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.time,
  });

  final String kind;
  final String outletName;
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime time;

  List<String> toLines() {
    final stamp = DateFormat('dd/MM/yyyy HH:mm:ss').format(time);
    return [
      kind,
      outletName,
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)} (±${accuracy.toStringAsFixed(0)} m)',
      stamp,
    ];
  }
}

Uint8List addWatermarkToJpeg(
  Uint8List input,
  List<String> lines, {
  int maxWidth = 1280,
}) {
  final decoded = img.decodeImage(input);
  if (decoded == null) return input;
  var image = decoded;
  if (image.width > maxWidth) {
    final height = (image.height * maxWidth / image.width).round();
    image = img.copyResize(
      image,
      width: maxWidth,
      height: height,
      interpolation: img.Interpolation.average,
    );
  }
  final font = image.width >= 900 ? img.arial24 : img.arial14;
  const padding = 12;
  final lineHeight = font.lineHeight + 4;
  final boxHeight = padding * 2 + lineHeight * lines.length;
  final top = (image.height - boxHeight).clamp(0, image.height);
  img.fillRect(
    image,
    x1: 0,
    y1: top,
    x2: image.width,
    y2: image.height,
    color: img.ColorRgba8(0, 0, 0, 150),
  );
  var y = top + padding;
  for (final line in lines) {
    img.drawString(
      image,
      line,
      font: font,
      x: padding,
      y: y,
      color: img.ColorRgba8(255, 255, 255, 255),
    );
    y += lineHeight;
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 82));
}

class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<Uint8List?> takePhoto({bool frontCamera = true}) async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: frontCamera ? CameraDevice.front : CameraDevice.rear,
      maxWidth: 1600,
      imageQuality: 92,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}

final photoServiceProvider = Provider<PhotoService>((ref) => PhotoService());
