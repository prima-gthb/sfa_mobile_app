import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/models/canvass.dart';
import '../sync/sync_repository.dart';
import 'canvass_repository.dart';

final canvassRepositoryProvider = Provider<CanvassRepository>((ref) {
  return CanvassRepository(
    ref.watch(sfaApiProvider),
    ref.watch(syncRepositoryProvider),
  );
});

final canvassCurrentProvider = FutureProvider.autoDispose<CanvassSession?>((ref) {
  return ref.watch(canvassRepositoryProvider).current();
});

final canvassWarehousesProvider = FutureProvider.autoDispose<CanvassWarehouses>((ref) {
  return ref.watch(canvassRepositoryProvider).warehouses();
});

final canvassSessionDetailProvider =
    FutureProvider.autoDispose.family<CanvassSession, String>((ref, name) {
  return ref.watch(canvassRepositoryProvider).sessionDetail(name);
});

final canvassVehicleStockProvider =
    FutureProvider.autoDispose.family<CanvassStockResult, String>((ref, session) {
  return ref.watch(canvassRepositoryProvider).vehicleStock(
        session: session.isEmpty ? null : session,
      );
});

final canvassHistoryProvider = FutureProvider.autoDispose<CanvassHistory>((ref) {
  return ref.watch(canvassRepositoryProvider).history();
});

final canvassSessionListProvider =
    FutureProvider.autoDispose.family<List<CanvassSession>, String>((ref, status) {
  return ref
      .watch(canvassRepositoryProvider)
      .sessionList(status: status.isEmpty ? null : status);
});

final canvassInvoiceDetailProvider =
    FutureProvider.autoDispose.family<CanvassInvoice, String>((ref, name) {
  return ref.watch(canvassRepositoryProvider).invoiceDetail(name);
});
