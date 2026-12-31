import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/sales_order.dart';
import '../../core/network/api_client.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

typedef SharePdfHandler = Future<void> Function(String path, String fileName);

class OrderPdfService {
  OrderPdfService(this._api, this._client, {SharePdfHandler? shareHandler})
      : _shareHandler = shareHandler ?? _defaultShare;

  final SfaApi _api;
  final ApiClient _client;
  final SharePdfHandler _shareHandler;

  static Future<void> _defaultShare(String path, String fileName) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path, mimeType: 'application/pdf')], title: fileName),
    );
  }

  Future<OrderPdfInfo> shareOrderPdf(String name) async {
    final info = await _api.orderPrintPdf(name);
    if (info.fileUrl.isEmpty) {
      throw StateError('URL PDF tidak tersedia.');
    }
    final bytes = await _client.downloadBytes(info.fileUrl);
    if (bytes.isEmpty) {
      throw StateError('PDF kosong dari server.');
    }
    final dir = await getTemporaryDirectory();
    final fileName = info.fileName.isNotEmpty ? info.fileName : '$name.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await _shareHandler(file.path, fileName);
    return info;
  }
}

final orderPdfServiceProvider = Provider<OrderPdfService>(
  (ref) => OrderPdfService(
    ref.watch(sfaApiProvider),
    ref.watch(apiClientProvider),
  ),
);
