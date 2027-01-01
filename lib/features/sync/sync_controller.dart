import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/config_providers.dart';
import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import '../../core/network/api_exception.dart';
import '../auth/auth_controller.dart';
import '../billing/billing_providers.dart';
import '../canvass/canvass_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../expense/expense_providers.dart';
import '../orders/order_providers.dart';
import '../outlets/outlet_providers.dart';
import '../visits/visit_providers.dart';
import 'sync_repository.dart';

class SyncState {
  const SyncState({
    this.syncing = false,
    this.lastPullAt,
    this.lastPushAt,
    this.pendingCount = 0,
    this.failedCount = 0,
    this.conflictCount = 0,
    this.reviewCount = 0,
    this.lastError,
    this.lastReport,
  });

  final bool syncing;
  final DateTime? lastPullAt;
  final DateTime? lastPushAt;
  final int pendingCount;
  final int failedCount;
  final int conflictCount;
  final int reviewCount;
  final String? lastError;
  final SyncPushReport? lastReport;

  SyncState copyWith({
    bool? syncing,
    DateTime? lastPullAt,
    DateTime? lastPushAt,
    int? pendingCount,
    int? failedCount,
    int? conflictCount,
    int? reviewCount,
    String? lastError,
    bool clearError = false,
    SyncPushReport? lastReport,
  }) => SyncState(
    syncing: syncing ?? this.syncing,
    lastPullAt: lastPullAt ?? this.lastPullAt,
    lastPushAt: lastPushAt ?? this.lastPushAt,
    pendingCount: pendingCount ?? this.pendingCount,
    failedCount: failedCount ?? this.failedCount,
    conflictCount: conflictCount ?? this.conflictCount,
    reviewCount: reviewCount ?? this.reviewCount,
    lastError: clearError ? null : (lastError ?? this.lastError),
    lastReport: lastReport ?? this.lastReport,
  );
}

final syncOutboxProvider = FutureProvider.autoDispose<List<SyncOutboxEntry>>((
  ref,
) async {
  final owner = ref.watch(currentOwnerProvider);
  if (owner == null) return const <SyncOutboxEntry>[];
  return ref.watch(appDatabaseProvider).getOutboxEntries(owner: owner);
});

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() {
    ref.listen(currentOwnerProvider, (previous, next) {
      if (previous == next) return;
      state = const SyncState();
      if (next != null) {
        Future<void>.microtask(refreshCounts);
      }
    });
    return const SyncState();
  }

  Future<void> refreshCounts() async {
    final owner = ref.read(currentOwnerProvider);
    if (owner == null) {
      state = state.copyWith(
        pendingCount: 0,
        failedCount: 0,
        conflictCount: 0,
        reviewCount: 0,
      );
      return;
    }
    final db = ref.read(appDatabaseProvider);
    final entries = await db.getOutboxEntries(owner: owner);
    state = state.copyWith(
      pendingCount: entries.where((e) => e.status == 'pending').length,
      failedCount: entries.where((e) => e.status == 'failed').length,
      conflictCount: entries.where((e) => e.status == 'conflict').length,
      reviewCount: entries.where((e) => e.status == 'review').length,
      lastPullAt: DateTime.tryParse(
        await db.getKv('sync_last_pull_at', owner: owner) ?? '',
      ),
      lastPushAt: DateTime.tryParse(
        await db.getKv('sync_last_push_at', owner: owner) ?? '',
      ),
    );
  }

  Future<void> notifyLocalChange() async {
    await refreshCounts();
    ref.invalidate(syncOutboxProvider);
    ref.invalidate(ordersProvider);
    _invalidateBillingAndSupervision();
  }

  void _invalidateBillingAndSupervision() {
    ref.invalidate(billingOutstandingProvider);
    ref.invalidate(paymentModesProvider);
    ref.invalidate(paymentDraftsProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(canvassCurrentProvider);
    ref.invalidate(canvassVehicleStockProvider);
    ref.invalidate(canvassHistoryProvider);
    ref.invalidate(canvassSessionListProvider);
    ref.invalidate(canvassSessionDetailProvider);
    ref.invalidate(canvassInvoiceDetailProvider);
    ref.invalidate(expenseClaimsProvider);
    ref.invalidate(outletRequestsProvider);
    ref.invalidate(geoTagRequestsProvider);
  }

  Future<SyncPushReport?> syncNow({bool pull = true}) async {
    if (state.syncing) return null;
    if (!ref.read(authControllerProvider).isLoggedIn) return null;
    final owner = ref.read(currentOwnerProvider);
    if (owner == null) return null;
    state = state.copyWith(syncing: true, clearError: true);
    SyncPushReport? report;
    String? error;
    try {
      final repo = ref.read(syncRepositoryProvider);
      final db = ref.read(appDatabaseProvider);
      if (pull) {
        await repo.pullMasters();
        await db.setKv(
          'sync_last_pull_at',
          DateTime.now().toIso8601String(),
          owner: owner,
        );
      }
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      report = await repo.pushOutbox(
        maxRetries: config.maxSyncRetries,
        deviceId: deviceId,
        appVersion: AppConfig.appVersion,
      );
      if (report.networkError != null) error = report.networkError;
    } catch (e) {
      error = e is ApiException ? e.message : e.toString();
    }
    final db = ref.read(appDatabaseProvider);
    final entries = await db.getOutboxEntries(owner: owner);
    state = SyncState(
      syncing: false,
      lastPullAt:
          DateTime.tryParse(
            await db.getKv('sync_last_pull_at', owner: owner) ?? '',
          ) ??
          state.lastPullAt,
      lastPushAt:
          DateTime.tryParse(
            await db.getKv('sync_last_push_at', owner: owner) ?? '',
          ) ??
          state.lastPushAt,
      pendingCount: entries.where((e) => e.status == 'pending').length,
      failedCount: entries.where((e) => e.status == 'failed').length,
      conflictCount: entries.where((e) => e.status == 'conflict').length,
      reviewCount: entries.where((e) => e.status == 'review').length,
      lastError: error,
      lastReport: report,
    );
    ref.invalidate(syncOutboxProvider);
    ref.invalidate(ordersProvider);
    ref.invalidate(visitsProvider);
    ref.invalidate(todayRouteProvider);
    _invalidateBillingAndSupervision();
    return report;
  }

  Future<void> retryEntry(String opUuid) async {
    await ref.read(syncRepositoryProvider).retryEntry(opUuid);
    await syncNow(pull: false);
  }

  Future<void> discardEntry(String opUuid, {String? reason}) async {
    await ref.read(syncRepositoryProvider).discardEntry(opUuid, reason: reason);
    await notifyLocalChange();
  }

  Future<void> markReview(String opUuid, {String? reason}) async {
    await ref
        .read(syncRepositoryProvider)
        .markForReview(opUuid, reason: reason);
    await notifyLocalChange();
  }

  Future<void> resolveConflict(String opUuid, {String? reason}) async {
    await ref
        .read(syncRepositoryProvider)
        .resolveConflictWithServer(opUuid, reason: reason);
    await notifyLocalChange();
  }
}
