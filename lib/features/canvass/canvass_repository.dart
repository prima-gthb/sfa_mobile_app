import 'dart:typed_data';

import '../../core/db/app_database.dart';
import '../../core/models/billing.dart';
import '../../core/models/canvass.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../sync/sync_repository.dart';

class CanvassRepository {
  CanvassRepository(this._api, this._syncRepository);

  final SfaApi _api;
  final SyncRepository _syncRepository;

  Future<CanvassWarehouses> warehouses() => _api.canvassVehicleWarehouses();

  Future<CanvassSession?> current() => _api.canvassCurrent();

  Future<CanvassSessionMutationResult> openSession(Map<String, dynamic> payload) =>
      _api.canvassSessionOpen(payload);

  Future<CanvassSessionMutationResult> closeSession({
    required String name,
    required double depositedAmount,
    List<CanvassDeposit> deposits = const [],
    String? notes,
  }) =>
      _api.canvassCloseSession(
        name: name,
        depositedAmount: depositedAmount,
        deposits: deposits.map((e) => e.toJson()).toList(),
        notes: notes,
      );

  Future<List<SyncOutboxEntry>> sessionBlockers(CanvassSession session) =>
      _syncRepository.sessionBlockingEntries(
        session.name,
        sessionUuid: session.uuid,
      );

  Future<CanvassSessionMutationResult> reconcile({required String name, String? notes}) =>
      _api.canvassReconcile(name: name, notes: notes);

  Future<List<CanvassSession>> sessionList({String? status, int limit = 30}) =>
      _api.canvassSessionList(status: status, limit: limit);

  Future<CanvassSession> sessionDetail(String name) => _api.canvassSessionDetail(name);

  Future<CanvassStockResult> vehicleStock({String? session, String? warehouse}) =>
      _api.canvassVehicleStock(session: session, warehouse: warehouse);

  Future<CanvassInvoice> invoiceDetail(String name) => _api.canvassInvoiceDetail(name);

  Future<CanvassHistory> history({int limit = 50}) => _api.canvassHistory(limit: limit);

  Future<CanvassStockMutationResult> stockLoad(
    Map<String, dynamic> payload,
  ) =>
      _api.canvassStockLoad(payload);

  Future<CanvassStockMutationResult> stockReturn(
    Map<String, dynamic> payload,
  ) =>
      _api.canvassStockReturn(payload);

  Future<CanvassInvoiceMutationResult> createInvoice(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    try {
      return await _api.canvassCreateInvoice(payload);
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      return _offlineInvoice(
        opType: 'canvass_invoice',
        payload: payload,
        maxRetries: maxRetries,
        deviceId: deviceId,
        appVersion: appVersion,
      );
    }
  }

  Future<CanvassInvoiceMutationResult> createReturn(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    try {
      return await _api.canvassCreateReturn(payload);
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      return _offlineInvoice(
        opType: 'canvass_return',
        payload: payload,
        maxRetries: maxRetries,
        deviceId: deviceId,
        appVersion: appVersion,
      );
    }
  }

  Future<CanvassInvoiceMutationResult> _offlineInvoice({
    required String opType,
    required Map<String, dynamic> payload,
    required int maxRetries,
    String? deviceId,
    String? appVersion,
  }) async {
    final uuid = (payload['uuid'] ?? '').toString();
    if (uuid.isEmpty) {
      throw ArgumentError('uuid wajib diisi untuk operasi $opType.');
    }
    await _syncRepository.enqueue(opType: opType, payload: payload, opUuid: uuid);
    final report = await _syncRepository.pushOutbox(
      maxRetries: maxRetries,
      deviceId: deviceId,
      appVersion: appVersion,
    );
    final opResult = report.result?.results
        .where((row) => row.opUuid == uuid)
        .firstOrNull;
    if (opResult != null) {
      CanvassInvoice? invoice;
      if (opResult.data?['invoice'] is Map) {
        invoice = CanvassInvoice.fromJson(
          Map<String, dynamic>.from(opResult.data!['invoice'] as Map),
        );
      }
      return CanvassInvoiceMutationResult(
        status: opResult.status == 'failed' ? 'review' : opResult.status,
        invoice: invoice,
        message: opResult.message,
      );
    }
    return CanvassInvoiceMutationResult(
      status: 'pending',
      message: report.networkError ??
          'Transaksi canvass tersimpan offline dan akan disinkronkan.',
    );
  }

  Future<CanvassPaymentMutationResult> createPayment(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final uuid = (payload['uuid'] ?? '').toString();
    if (uuid.isEmpty) {
      throw ArgumentError('uuid wajib diisi untuk pembayaran canvass.');
    }
    final basePayload = Map<String, dynamic>.from(payload);
    String? proofUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      try {
        proofUrl = await _api.uploadPrivateFile(
          photoBytes,
          filename: attachmentName ?? 'transfer_proof_$uuid.jpg',
        );
      } on ApiException catch (e) {
        if (!e.isNetwork) rethrow;
        return _enqueueAndPush(
          basePayload,
          uuid,
          maxRetries: maxRetries,
          deviceId: deviceId,
          appVersion: appVersion,
          photoBytes: photoBytes,
          attachmentName: attachmentName,
        );
      }
    }
    final sendPayload = proofUrl == null
        ? basePayload
        : {...basePayload, 'transfer_proof': proofUrl};
    try {
      return await _api.canvassCreatePayment(sendPayload);
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      return _enqueueAndPush(
        sendPayload,
        uuid,
        maxRetries: maxRetries,
        deviceId: deviceId,
        appVersion: appVersion,
      );
    }
  }

  Future<CanvassPaymentMutationResult> _enqueueAndPush(
    Map<String, dynamic> payload,
    String uuid, {
    required int maxRetries,
    String? deviceId,
    String? appVersion,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    await _syncRepository.enqueue(
      opType: 'canvass_payment',
      payload: payload,
      opUuid: uuid,
      photoBytes: photoBytes,
      attachmentName: attachmentName,
    );
    final report = await _syncRepository.pushOutbox(
      maxRetries: maxRetries,
      deviceId: deviceId,
      appVersion: appVersion,
    );
    final opResult = report.result?.results
        .where((row) => row.opUuid == uuid)
        .firstOrNull;
    if (opResult != null) {
      PaymentEntryDraft? payment;
      if (opResult.data?['payment'] is Map) {
        payment = PaymentEntryDraft.fromJson(
          Map<String, dynamic>.from(opResult.data!['payment'] as Map),
        );
      }
      return CanvassPaymentMutationResult(
        status: opResult.errorCode == 'payment_exceeds_available'
            ? 'review'
            : opResult.status,
        payment: payment,
        message: opResult.message,
      );
    }
    return CanvassPaymentMutationResult(
      status: 'pending',
      message: report.networkError ??
          'Pembayaran canvass tersimpan offline dan akan disinkronkan.',
    );
  }
}
