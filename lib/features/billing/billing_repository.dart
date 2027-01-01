import 'dart:typed_data';

import '../../core/models/billing.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../sync/sync_repository.dart';

class PaymentMutationOutcome {
  const PaymentMutationOutcome({
    required this.status,
    this.payment,
    this.message,
  });

  final String status;
  final PaymentEntryDraft? payment;
  final String? message;

  bool get isSynced => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict';
  bool get isPending => status == 'pending';
  bool get isFailed => status == 'failed';
  bool get isReview => status == 'review';
}

class BillingRepository {
  BillingRepository(this._api, this._syncRepository);

  final SfaApi _api;
  final SyncRepository _syncRepository;

  Future<BillingOutstandingResult> outstanding({
    String? fromDate,
    String? toDate,
    String? customer,
    String? salesPerson,
    bool onlyOverdue = false,
    int limit = 100,
  }) =>
      _api.billingOutstanding(
        fromDate: fromDate,
        toDate: toDate,
        customer: customer,
        salesPerson: salesPerson,
        onlyOverdue: onlyOverdue,
        limit: limit,
      );

  Future<List<PaymentMode>> paymentModes({String? company}) =>
      _api.billingPaymentModes(company: company);

  Future<List<PaymentEntryDraft>> paymentDrafts({String? status, int limit = 50}) async {
    final result = await _api.paymentDraftList(status: status, limit: limit);
    return result.payments;
  }

  Future<PaymentEntryDraft> paymentDraftDetail({String? name, String? uuid}) =>
      _api.paymentDraftDetail(name: name, uuid: uuid);

  Future<PaymentMutationOutcome> submitPayment({String? name, String? uuid}) async {
    final result = await _api.submitPayment(name: name, uuid: uuid);
    return PaymentMutationOutcome(
      status: result.status,
      payment: result.payment,
      message: result.message,
    );
  }

  Future<PaymentMutationOutcome> createDraft(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final uuid = (payload['uuid'] ?? '').toString();
    if (uuid.isEmpty) {
      throw ArgumentError('uuid wajib diisi untuk draft pembayaran.');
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
      final result = await _api.createPaymentDraft(sendPayload);
      return PaymentMutationOutcome(
        status: result.status,
        payment: result.payment,
        message: result.message,
      );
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

  Future<PaymentMutationOutcome> _enqueueAndPush(
    Map<String, dynamic> payload,
    String uuid, {
    required int maxRetries,
    String? deviceId,
    String? appVersion,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    await _syncRepository.enqueue(
      opType: 'payment_entry_draft',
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
      final data = opResult.data;
      PaymentEntryDraft? payment;
      if (data != null && data['payment'] is Map) {
        payment = PaymentEntryDraft.fromJson(
          Map<String, dynamic>.from(data['payment'] as Map),
        );
      }
      return PaymentMutationOutcome(
        status: opResult.errorCode == 'payment_exceeds_available'
            ? 'review'
            : opResult.status,
        payment: payment,
        message: opResult.message,
      );
    }
    if (report.networkError != null) {
      return PaymentMutationOutcome(
        status: 'pending',
        message: 'Draft pembayaran tersimpan offline dan akan disinkronkan.',
      );
    }
    return const PaymentMutationOutcome(
      status: 'pending',
      message: 'Draft pembayaran masuk antrean sinkronisasi.',
    );
  }
}
