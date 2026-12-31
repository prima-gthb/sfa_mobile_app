import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/models/billing.dart';
import '../sync/sync_repository.dart';
import 'billing_repository.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(
    ref.watch(sfaApiProvider),
    ref.watch(syncRepositoryProvider),
  );
});

final billingOutstandingProvider =
    FutureProvider.autoDispose.family<BillingOutstandingResult, bool>((ref, onlyOverdue) {
  return ref.watch(billingRepositoryProvider).outstanding(onlyOverdue: onlyOverdue);
});

final paymentModesProvider =
    FutureProvider.autoDispose<List<PaymentMode>>((ref) {
  return ref.watch(billingRepositoryProvider).paymentModes();
});

final paymentDraftsProvider =
    FutureProvider.autoDispose.family<List<PaymentEntryDraft>, String>((ref, status) {
  return ref
      .watch(billingRepositoryProvider)
      .paymentDrafts(status: status.isEmpty ? null : status);
});

final paymentDraftDetailProvider =
    FutureProvider.autoDispose.family<PaymentEntryDraft, String>((ref, name) {
  return ref.watch(billingRepositoryProvider).paymentDraftDetail(name: name);
});
