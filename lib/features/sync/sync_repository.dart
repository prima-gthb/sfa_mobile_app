import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/sales_order.dart';
import '../../core/models/stock.dart';
import '../../core/models/sync.dart';
import '../../core/models/visit.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';
import 'outbox_policy.dart';

const pullCustomerCursorKey = 'sync_pull_customer_cursor';
const pullItemCursorKey = 'sync_pull_item_cursor';
const maxPushOperationsPerBatch = 100;
const outboxBatchLimitRequeueKey = 'outbox_batch_limit_requeue_v1';
const stockStageKey = 'sync_stock_stage';
const catalogReplaceDoneKey = 'catalog_replace_done';
const outletSyncCycleKey = 'outlets_sync_cycle_id';

class SyncPushReport {
  const SyncPushReport({
    this.result,
    this.networkError,
    this.entriesProcessed = 0,
  });

  final SyncPushResult? result;
  final String? networkError;
  final int entriesProcessed;
}

class _PushBatchOutcome {
  const _PushBatchOutcome({
    this.result,
    this.networkError,
    this.processed = 0,
    this.apiFailure = false,
  });

  final SyncPushResult? result;
  final String? networkError;
  final int processed;
  final bool apiFailure;
}

class _OutboxHold {
  const _OutboxHold(this.entry, this.message);

  final SyncOutboxEntry entry;
  final String message;
}

class _OutboxPlan {
  const _OutboxPlan({required this.batch, required this.holds});

  final List<SyncOutboxEntry> batch;
  final List<_OutboxHold> holds;
}

class SyncRepository {
  SyncRepository(this._api, this._db, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;

  static String _photoPayloadField(String opType) =>
      opType == 'payment_entry_draft' || opType == 'canvass_payment'
      ? 'transfer_proof'
      : 'photo';

  OwnerScope _requireOwner() {
    final owner = _owner;
    if (owner == null || !owner.isValid) {
      throw StateError('Pemilik data lokal belum tersedia.');
    }
    return owner;
  }

  Future<SyncPullData> pullMasters() async {
    final owner = _requireOwner();
    final fullCatalogRefresh =
        await _db.getKv(catalogFullRefreshPendingKey, owner: owner) == '1';
    var catalogReplaced =
        await _db.getKv(catalogReplaceDoneKey, owner: owner) == '1';
    if (!fullCatalogRefresh && catalogReplaced) {
      await _db.setKv(catalogReplaceDoneKey, '', owner: owner);
      catalogReplaced = false;
    }
    var customerCursor = _normalizeCursor(
      await _db.getKv(pullCustomerCursorKey, owner: owner),
    );
    var itemCursor = _normalizeCursor(
      await _db.getKv(pullItemCursorKey, owner: owner),
    );
    if (fullCatalogRefresh &&
        !catalogReplaced &&
        (customerCursor != null || itemCursor != null)) {
      customerCursor = null;
      itemCursor = null;
      await _db.setKv(pullCustomerCursorKey, '', owner: owner);
      await _db.setKv(pullItemCursorKey, '', owner: owner);
    }
    var firstPage = customerCursor == null && itemCursor == null;
    if (firstPage) {
      await _db.setKv(stockStageKey, '', owner: owner);
    }
    final storedCycleId = await _db.getKv(outletSyncCycleKey, owner: owner);
    final hasStoredCycle =
        storedCycleId != null && storedCycleId.trim().isNotEmpty;
    final outletCycleId = firstPage || !hasStoredCycle
        ? const Uuid().v4()
        : storedCycleId.trim();
    final pruneStaleOutlets = firstPage || hasStoredCycle;
    await _db.setKv(outletSyncCycleKey, outletCycleId, owner: owner);
    final stagedStock = firstPage
        ? <String, StockSnapshotRow>{}
        : await _loadStagedStock(owner);
    SyncPullData? latest;
    SyncPullData? extrasPage;
    final disabledCodes = <String>{};
    final inactiveOutlets = <String>{};

    while (true) {
      final requestExtras = extrasPage == null;
      final data = await _api.syncPull(
        customerCursor: customerCursor,
        itemCursor: itemCursor,
        includeExtras: requestExtras,
      );
      latest = data;
      if (requestExtras) extrasPage = data;
      final syncedAt = data.syncedAt ?? DateTime.now();
      final pageDisabled = <String>{
        for (final item in data.items)
          if (item.disabled && item.itemCode.isNotEmpty) item.itemCode,
        ...data.inactiveItemCodes,
      };
      disabledCodes.addAll(pageDisabled);
      inactiveOutlets.addAll(data.inactiveCustomers);
      final replaceCatalog = fullCatalogRefresh && firstPage;
      await _db.cacheCatalogItems(
        data.items,
        owner: owner,
        syncedAt: syncedAt,
        replace: replaceCatalog,
      );
      if (replaceCatalog) {
        catalogReplaced = true;
        await _db.setKv(catalogReplaceDoneKey, '1', owner: owner);
      }
      if (pageDisabled.isNotEmpty) {
        await _db.removeInactiveItems(pageDisabled, owner: owner);
      }
      if (data.customers.isNotEmpty) {
        await _db.cacheOutlets(
          data.customers,
          owner: owner,
          syncCycleId: outletCycleId,
        );
      }
      if (requestExtras) {
        await _cachePullExtras(data, owner: owner, syncedAt: syncedAt);
      }
      for (final row in data.stockSnapshot) {
        if (row.itemCode.isEmpty || row.warehouse.isEmpty) continue;
        stagedStock['${row.itemCode}|${row.warehouse}'] = row;
      }
      if (data.stockSnapshot.isNotEmpty) {
        await _db.setKv(
          stockStageKey,
          jsonEncode(stagedStock.values.map((ear) => ear.toJson()).toList()),
          owner: owner,
        );
      }
      final nextCustomerCursor = data.nextCustomerCursor ?? customerCursor;
      final nextItemCursor = data.nextItemCursor ?? itemCursor;
      final customersDone =
          !data.hasMoreCustomers || nextCustomerCursor == customerCursor;
      final itemsDone = !data.hasMoreItems || nextItemCursor == itemCursor;
      customerCursor = nextCustomerCursor;
      itemCursor = nextItemCursor;
      // Cursor baru disimpan setelah seluruh halaman berhasil ditulis ke database.
      if (customerCursor != null) {
        await _db.setKv(pullCustomerCursorKey, customerCursor, owner: owner);
      }
      if (itemCursor != null) {
        await _db.setKv(pullItemCursorKey, itemCursor, owner: owner);
      }
      firstPage = false;
      if (customersDone && itemsDone) break;
    }

    final data = latest;
    await _db.cacheStockSnapshots(
      stagedStock.values.toList(),
      owner: owner,
      syncedAt: data.syncedAt ?? DateTime.now(),
    );
    await _db.setKv(stockStageKey, '', owner: owner);
    final removedOutlets = <String>{...inactiveOutlets};
    if (inactiveOutlets.isNotEmpty) {
      await _db.removeInactiveOutlets(inactiveOutlets, owner: owner);
    }
    if (pruneStaleOutlets) {
      removedOutlets.addAll(
        await _db.removeOutletsNotInCycle(outletCycleId, owner: owner),
      );
    }
    if (removedOutlets.isNotEmpty) {
      await _markOutboxWithInactiveOutlets(owner, removedOutlets);
    }
    await _db.setKv(outletSyncCycleKey, '', owner: owner);
    if (fullCatalogRefresh && catalogReplaced) {
      await _db.setKv(catalogFullRefreshPendingKey, '0', owner: owner);
      await _db.setKv(catalogReplaceDoneKey, '', owner: owner);
    }
    await _db.setKv(pullCustomerCursorKey, '', owner: owner);
    await _db.setKv(pullItemCursorKey, '', owner: owner);
    final decisions = extrasPage.queueDecisions;
    if (decisions.isNotEmpty) {
      await _applyQueueDecisions(owner, decisions);
    }
    await _markOfflineOrdersWithDisabledItems(owner, disabledCodes);
    await _db.setKv(
      'sync_masters_at',
      (data.syncedAt ?? DateTime.now()).toIso8601String(),
      owner: owner,
    );
    final extras = extrasPage;
    return SyncPullData(
      serverTime: data.serverTime,
      stockSyncedAt: data.stockSyncedAt,
      customers: data.customers,
      items: data.items,
      warehouses: extras.warehouses.isNotEmpty
          ? extras.warehouses
          : data.warehouses,
      stockSnapshot: stagedStock.values.toList(),
      pricingRules: extras.pricingRules.isNotEmpty
          ? extras.pricingRules
          : data.pricingRules,
      salesOrders: extras.salesOrders.isNotEmpty
          ? extras.salesOrders
          : data.salesOrders,
      salesPerson: data.salesPerson ?? extras.salesPerson,
      employeeName: data.employeeName ?? extras.employeeName,
      inactiveItemCodes: disabledCodes.toList(),
      hasMoreCustomers: data.hasMoreCustomers,
      hasMoreItems: data.hasMoreItems,
      nextCustomerCursor: data.nextCustomerCursor,
      nextItemCursor: data.nextItemCursor,
      inactiveCustomers: inactiveOutlets.toList(),
      queueDecisions: extras.queueDecisions,
    );
  }

  String? _normalizeCursor(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  Future<Map<String, StockSnapshotRow>> _loadStagedStock(
    OwnerScope owner,
  ) async {
    final raw = await _db.getKv(stockStageKey, owner: owner);
    if (raw == null || raw.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return {};
      final result = <String, StockSnapshotRow>{};
      for (final item in decoded) {
        if (item is! Map) continue;
        final row = StockSnapshotRow.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (row.itemCode.isEmpty || row.warehouse.isEmpty) continue;
        result['${row.itemCode}|${row.warehouse}'] = row;
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> _cachePullExtras(
    SyncPullData data, {
    required OwnerScope owner,
    required DateTime syncedAt,
  }) async {
    await _db.cacheWarehouses(
      data.warehouses,
      owner: owner,
      syncedAt: syncedAt,
    );
    if (data.salesOrders.isNotEmpty) {
      await _db.cacheOrders(data.salesOrders, owner: owner, syncedAt: syncedAt);
    }
  }

  Future<List<SyncOutboxEntry>> sessionBlockingEntries(
    String sessionName, {
    String? sessionUuid,
  }) async {
    final owner = _requireOwner();
    final identifiers = <String>{
      sessionName.trim(),
      if (sessionUuid != null) sessionUuid.trim(),
    }..remove('');
    if (identifiers.isEmpty) return const [];
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: activeOutboxStatuses,
    );
    return entries.where((entry) {
      if (entry.opType == queueActionOpType) return false;
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        return false;
      }
      for (final key in const ['session', 'canvass_session']) {
        final value = payload[key]?.toString().trim();
        if (value != null && value.isNotEmpty && identifiers.contains(value)) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  Future<void> _applyQueueDecisions(
    OwnerScope owner,
    List<QueueDecision> decisions,
  ) async {
    for (final decision in decisions) {
      final decisionLabel = decision.decision.trim();
      final normalized = decisionLabel.toLowerCase();
      if (normalized != 'ditolak' && normalized != 'sudah dicatat') continue;
      if (decision.transactionUuid.trim().isEmpty) continue;
      final entries = await _db.getOutboxEntries(
        owner: owner,
        statuses: activeOutboxStatuses,
      );
      for (final entry in entries) {
        if (entry.opType == queueActionOpType) continue;
        if (!_entryMatchesDecision(entry, decision)) continue;
        await _archiveEntryForDecision(owner, entry, decision);
      }
    }
  }

  Future<void> _archiveEntryForDecision(
    OwnerScope owner,
    SyncOutboxEntry entry,
    QueueDecision decision,
  ) async {
    final decisionLabel = decision.decision.trim();
    final reference = (decision.reference ?? '').trim();
    final reason = (decision.reason ?? '').trim();
    final note =
        'Diarsipkan ($decisionLabel): '
        '${reference.isEmpty ? '-' : reference} - '
        '${reason.isEmpty ? '-' : reason}';
    final existingServer = entry.serverName?.trim() ?? '';
    await _db.updateOutboxEntry(
      entry.opUuid,
      owner: owner,
      status: const Value('archived'),
      lastError: Value(note),
      nextAttemptAt: const Value(null),
      serverName: Value(
        existingServer.isNotEmpty
            ? existingServer
            : (reference.isEmpty ? null : reference),
      ),
    );
    await _markDependentsForReview(owner, entry, decision);
  }

  String? _canonicalReviewOpType(String? raw) {
    const aliases = {
      'canvass.invoice': 'canvass_invoice',
      'canvass.return': 'canvass_return',
      'canvass.create_return': 'canvass_return',
      'canvass.payment': 'canvass_payment',
      'payment_draft': 'payment_entry_draft',
      'billing_payment_draft': 'payment_entry_draft',
      'visit.checkin': 'visit_checkin',
      'visit.checkout': 'visit_checkout',
      'attendance.checkin': 'attendance_checkin',
      'attendance.checkout': 'attendance_checkout',
    };
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return aliases[trimmed] ?? trimmed;
  }

  bool _entryMatchesDecision(SyncOutboxEntry entry, QueueDecision decision) {
    final decisionType = _canonicalReviewOpType(decision.transactionType);
    final entryType = _canonicalReviewOpType(entry.opType);
    if (decisionType != null && decisionType.isNotEmpty && entryType != decisionType) {
      return false;
    }
    final target = decision.transactionUuid.trim();
    if (target.isEmpty) return false;
    if (entry.opUuid == target) return true;
    final payload = _decodePayload(entry.payloadJson);
    return payload['uuid']?.toString().trim() == target;
  }

  Set<String> _entryIdentifiers(SyncOutboxEntry entry) {
    final identifiers = <String>{entry.opUuid};
    final serverName = entry.serverName?.trim() ?? '';
    if (serverName.isNotEmpty) identifiers.add(serverName);
    final payload = _decodePayload(entry.payloadJson);
    for (final key in const ['uuid', 'name']) {
      final value = payload[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) identifiers.add(value);
    }
    return identifiers;
  }

  Future<void> _markDependentsForReview(
    OwnerScope owner,
    SyncOutboxEntry archivedEntry,
    QueueDecision decision,
  ) async {
    final archivedIds = _entryIdentifiers(archivedEntry);
    final archivedKey = _isVisitRelated(archivedEntry)
        ? _visitKey(archivedEntry)
        : null;
    final all = await _db.getOutboxEntries(owner: owner);
    final reference = (decision.reference ?? '').trim();
    final message =
        'Entri terkait diarsipkan (${decision.decision.trim()}: '
        '${reference.isEmpty ? '-' : reference}). Perlu ditinjau.';
    for (final other in all) {
      if (other.opUuid == archivedEntry.opUuid) continue;
      if (!activeOutboxStatuses.contains(other.status)) continue;
      if (other.opType == queueActionOpType) continue;
      var dependent = false;
      if (archivedKey != null && _isVisitRelated(other)) {
        final key = _visitKey(other);
        if (key != null && (key == archivedKey || archivedIds.contains(key))) {
          dependent = true;
        }
      }
      if (!dependent) {
        final payload = _decodePayload(other.payloadJson);
        for (final refKey in const [
          'store_visit',
          'visit',
          'return_against',
          'sales_invoice',
          'payment_entry',
        ]) {
          final value = payload[refKey]?.toString().trim();
          if (value != null &&
              value.isNotEmpty &&
              archivedIds.contains(value)) {
            dependent = true;
            break;
          }
        }
      }
      if (!dependent) continue;
      await _db.updateOutboxEntry(
        other.opUuid,
        owner: owner,
        status: const Value('review'),
        lastError: Value(message),
        nextAttemptAt: const Value(null),
      );
    }
  }

  Future<void> _markOutboxWithInactiveOutlets(
    OwnerScope owner,
    Set<String> inactiveOutlets,
  ) async {
    if (inactiveOutlets.isEmpty) return;
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: const ['pending', 'failed', 'review'],
    );
    for (final entry in entries) {
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(jsonDecode(entry.payloadJson) as Map);
      } catch (_) {
        continue;
      }
      final customer = payload['customer']?.toString().trim();
      if (customer == null || !inactiveOutlets.contains(customer)) continue;
      final message =
          'Outlet $customer nonaktif atau di luar wilayah. Perlu ditinjau.';
      if (entry.status == 'review' && entry.lastError == message) continue;
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        status: const Value('review'),
        lastError: Value(message),
        nextAttemptAt: const Value(null),
      );
    }
  }

  Future<void> _requeueBatchLimitFailures(OwnerScope owner) async {
    final done = await _db.getKv(outboxBatchLimitRequeueKey, owner: owner);
    if (done == '1') return;
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: const ['failed'],
    );
    for (final entry in entries) {
      final error = (entry.lastError ?? '').toLowerCase();
      if (!error.contains('100 operasi')) continue;
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        status: const Value('pending'),
        attempts: const Value(0),
        lastError: const Value(null),
        nextAttemptAt: const Value(null),
      );
    }
    await _db.setKv(outboxBatchLimitRequeueKey, '1', owner: owner);
  }

  Future<void> _markOfflineOrdersWithDisabledItems(
    OwnerScope owner,
    Set<String> disabled,
  ) async {
    if (disabled.isEmpty) return;
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: const ['pending', 'failed', 'review'],
    );
    for (final entry in entries) {
      if (entry.opType != 'sales_order' &&
          entry.opType != 'sales_order_update') {
        continue;
      }
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        continue;
      }
      final blocked = <String>{};
      final items = payload['items'];
      if (items is List) {
        for (final raw in items) {
          if (raw is Map) {
            final code = raw['item_code']?.toString();
            if (code != null && disabled.contains(code)) blocked.add(code);
          }
        }
      }
      if (blocked.isEmpty) continue;
      final message =
          'Order berisi item nonaktif: ${blocked.join(', ')}. Perlu ditinjau.';
      if (entry.status == 'review' && entry.lastError == message) continue;
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        status: const Value('review'),
        lastError: Value(message),
        nextAttemptAt: const Value(null),
      );
    }
  }

  Future<bool> enqueue({
    required String opType,
    required Map<String, dynamic> payload,
    String? opUuid,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final uuid =
        opUuid ?? payload['uuid']?.toString() ?? payload['name']?.toString();
    if (uuid == null || uuid.isEmpty) {
      throw ArgumentError('op_uuid tidak tersedia untuk operasi $opType');
    }
    return _db.enqueueOutbox(
      owner: _requireOwner(),
      opUuid: uuid,
      opType: opType,
      payloadJson: jsonEncode(payload),
      photoBytes: photoBytes,
      attachmentName: attachmentName,
    );
  }

  Future<SyncPushReport> pushOutbox({
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    final owner = _requireOwner();
    await _requeueBatchLimitFailures(owner);
    final results = <SyncOperationResult>[];
    var total = 0;
    var success = 0;
    var exists = 0;
    var conflict = 0;
    var failed = 0;
    var entriesProcessed = 0;
    String? networkError;
    var serverResponded = false;
    final syncUuid = const Uuid().v4();

    while (true) {
      final now = DateTime.now();
      final all = await _db.getOutboxEntries(owner: owner);
      if (all.isEmpty) break;
      final plan = _planOutbox(all, now);
      await _applyHolds(owner, plan.holds);
      if (plan.batch.isEmpty) break;
      final head = plan.batch.first;

      final outcome = await _pushBatch(
        plan.batch,
        owner: owner,
        maxRetries: maxRetries,
        syncUuid: syncUuid,
      );
      entriesProcessed += outcome.processed;
      networkError ??= outcome.networkError;
      if (outcome.result != null) {
        serverResponded = true;
        final r = outcome.result!;
        results.addAll(r.results);
        total += r.total;
        success += r.success;
        exists += r.exists;
        conflict += r.conflict;
        failed += r.failed;
      }
      if (outcome.apiFailure) break;

      if (head.opType == 'visit_checkin') {
        final resultMap = <String, SyncOperationResult>{
          for (final row
              in outcome.result?.results ?? const <SyncOperationResult>[])
            row.opUuid: row,
        };
        final headResult = resultMap[head.opUuid];
        if (headResult != null && headResult.isSuccess) {
          final mapping = await _buildVisitMapping(
            owner,
            plan.batch,
            outcome.result,
          );
          if (mapping.isNotEmpty) {
            await _remapVisitReferences(owner, mapping);
          }
        } else if (_isActiveVisitRejection(headResult)) {
          await _markVisitWaiting(
            owner,
            head,
            (headResult?.message ?? '').trim().isEmpty
                ? 'Menunggu kunjungan sebelumnya ditutup.'
                : headResult!.message!,
          );
        }
      }
    }

    if (!serverResponded) {
      return SyncPushReport(
        networkError: networkError,
        entriesProcessed: entriesProcessed,
      );
    }

    final combined = SyncPushResult(
      results: results,
      total: total,
      success: success,
      exists: exists,
      conflict: conflict,
      failed: failed,
    );
    if (entriesProcessed > 0) {
      await _writeSyncLog(
        combined,
        syncUuid: syncUuid,
        deviceId: deviceId,
        appVersion: appVersion,
      );
      await _db.setKv(
        'sync_last_push_at',
        DateTime.now().toIso8601String(),
        owner: owner,
      );
    }
    return SyncPushReport(
      result: combined,
      networkError: networkError,
      entriesProcessed: entriesProcessed,
    );
  }

  _OutboxPlan _planOutbox(List<SyncOutboxEntry> all, DateTime now) {
    final transactions = _planOutboxPass(all, now, allowLocations: false);
    if (transactions.batch.isNotEmpty) return transactions;
    return _planOutboxPass(all, now, allowLocations: true);
  }

  bool _isLocationPoint(SyncOutboxEntry entry) =>
      entry.opType == 'location_point';

  _OutboxPlan _planOutboxPass(
    List<SyncOutboxEntry> all,
    DateTime now, {
    required bool allowLocations,
  }) {
    final batch = <SyncOutboxEntry>[];
    final selected = <String>{};
    final holds = <_OutboxHold>[];
    final rootBlocker = <String, SyncOutboxEntry>{};
    final syncedCheckin = <String, SyncOutboxEntry>{};
    final syncedCheckoutKeys = <String>{};
    final unresolvedByKey = <String, SyncOutboxEntry>{};
    final unresolvedCheckinByKey = <String, SyncOutboxEntry>{};
    final seenVisitKeys = <String>[];
    SyncOutboxEntry? pendingAttendanceCheckin;
    String? batchKind;
    String? batchVisitKey;
    var batchClosed = false;

    for (final entry in all) {
      if (!allowLocations && _isLocationPoint(entry)) continue;
      if (entry.status == 'archived') continue;
      final visitRelated = _isVisitRelated(entry);
      final key = visitRelated ? _visitKey(entry) : null;
      if (key != null && !seenVisitKeys.contains(key)) {
        seenVisitKeys.add(key);
      }
      if (entry.status == 'synced') {
        if (key != null) {
          final serverName = entry.serverName?.trim() ?? '';
          if (entry.opType == 'visit_checkin') {
            syncedCheckin[key] = entry;
            if (serverName.isNotEmpty) {
              syncedCheckin[serverName] = entry;
              if (!seenVisitKeys.contains(serverName)) {
                seenVisitKeys.add(serverName);
              }
            }
          }
          if (entry.opType == 'visit_checkout') {
            syncedCheckoutKeys.add(key);
            if (serverName.isNotEmpty) syncedCheckoutKeys.add(serverName);
          }
        }
        continue;
      }
      if (entry.opType == 'attendance_checkin') {
        pendingAttendanceCheckin = entry;
      }
      if (entry.opType == 'visit_checkin' && key != null) {
        unresolvedCheckinByKey[key] = entry;
      }
      final isPending = entry.status == 'pending';
      final scheduledLater =
          isPending &&
          entry.nextAttemptAt != null &&
          entry.nextAttemptAt!.isAfter(now);
      final isDue = isPending && !scheduledLater;

      SyncOutboxEntry? blocker;
      String? fallback;
      if (visitRelated && key != null) {
        final previous = unresolvedByKey[key];
        if (previous != null && !selected.contains(previous.opUuid)) {
          blocker = rootBlocker[previous.opUuid] ?? previous;
          fallback = 'Menunggu operasi kunjungan sebelumnya.';
        } else if (entry.opType == 'visit_checkin') {
          for (final otherKey in seenVisitKeys) {
            if (otherKey == key) continue;
            final other = _blockingVisitEntry(
              checkin: syncedCheckin[otherKey],
              checkoutSynced: syncedCheckoutKeys.contains(otherKey),
              unresolved: unresolvedByKey[otherKey],
              pendingCheckin: unresolvedCheckinByKey[otherKey],
              selected: selected,
            );
            if (other != null) {
              blocker = rootBlocker[other.opUuid] ?? other;
              fallback = 'Kunjungan sebelumnya masih terbuka di server.';
              break;
            }
          }
        }
      } else if (entry.opType == 'attendance_checkout' &&
          pendingAttendanceCheckin != null &&
          !selected.contains(pendingAttendanceCheckin.opUuid)) {
        blocker =
            rootBlocker[pendingAttendanceCheckin.opUuid] ??
            pendingAttendanceCheckin;
        fallback = 'Absensi masuk belum berhasil sinkron.';
      }

      if (!isDue || blocker != null) {
        if (key != null) unresolvedByKey[key] = entry;
        if (isDue && blocker != null) {
          final root = rootBlocker[blocker.opUuid] ?? blocker;
          rootBlocker[entry.opUuid] = root;
          holds.add(_OutboxHold(entry, _messageForBlocker(root, fallback)));
        }
        continue;
      }

      bool canJoinBatch;
      if (batchKind == null) {
        canJoinBatch = true;
      } else if (batchClosed) {
        canJoinBatch = false;
      } else if (batchKind == 'visit') {
        canJoinBatch =
            visitRelated &&
            entry.opType != 'visit_checkin' &&
            key != null &&
            key == batchVisitKey;
      } else if (batchKind == 'plain') {
        canJoinBatch = !visitRelated && !_isLocationPoint(entry);
      } else if (batchKind == 'location') {
        canJoinBatch = _isLocationPoint(entry);
      } else {
        canJoinBatch = false;
      }
      if (!canJoinBatch) break;
      if (batch.length >= maxPushOperationsPerBatch) break;

      batch.add(entry);
      selected.add(entry.opUuid);
      if (batchKind == null) {
        if (entry.opType == 'visit_checkin') {
          batchKind = 'checkin';
          batchClosed = true;
        } else if (visitRelated) {
          batchKind = 'visit';
          batchVisitKey = key;
        } else if (_isLocationPoint(entry)) {
          batchKind = 'location';
        } else {
          batchKind = 'plain';
        }
      }
      if (key != null) unresolvedByKey[key] = entry;
    }
    return _OutboxPlan(batch: batch, holds: holds);
  }

  SyncOutboxEntry? _blockingVisitEntry({
    required SyncOutboxEntry? checkin,
    required bool checkoutSynced,
    required SyncOutboxEntry? unresolved,
    required SyncOutboxEntry? pendingCheckin,
    required Set<String> selected,
  }) {
    if (checkin != null && !checkoutSynced) {
      if (unresolved == null || selected.contains(unresolved.opUuid)) {
        return null;
      }
      final isVisitStep =
          unresolved.opType == 'visit_checkin' ||
          unresolved.opType == 'visit_checkout';
      // Transaksi lain (order, pembayaran) yang gagal tidak boleh menahan
      // check-in kunjungan berikutnya; server tetap penentu kunjungan aktif.
      return isVisitStep ? unresolved : null;
    }
    if (checkin == null &&
        pendingCheckin != null &&
        pendingCheckin.opType == 'visit_checkin' &&
        !selected.contains(pendingCheckin.opUuid)) {
      return pendingCheckin;
    }
    return null;
  }

  bool _isActiveVisitRejection(SyncOperationResult? result) {
    if (result == null || result.isSuccess) return false;
    final message = (result.message ?? '').toLowerCase();
    return message.contains('masih ada kunjungan berstatus') ||
        message.contains('masih ada kunjungan checked in') ||
        result.errorCode == 'active_visit_exists';
  }

  Future<void> _markVisitWaiting(
    OwnerScope owner,
    SyncOutboxEntry entry,
    String message,
  ) async {
    final exponent = math.min(entry.attempts, 5);
    final delayMinutes = math.min(30, 1 << exponent);
    await _db.updateOutboxEntry(
      entry.opUuid,
      owner: owner,
      status: const Value('pending'),
      attempts: Value(entry.attempts),
      lastError: Value(message),
      nextAttemptAt: Value(DateTime.now().add(Duration(minutes: delayMinutes))),
    );
  }

  bool _isVisitRelated(SyncOutboxEntry entry) {
    if (entry.opType == 'visit_checkin' ||
        entry.opType == 'visit_checkout') {
      return true;
    }
    return _visitKey(entry) != null;
  }

  String? _visitKey(SyncOutboxEntry entry) {
    Map<String, dynamic> payload;
    try {
      payload = Map<String, dynamic>.from(jsonDecode(entry.payloadJson) as Map);
    } catch (_) {
      return null;
    }
    if (entry.opType == 'visit_checkin') {
      final uuid = payload['uuid']?.toString();
      return uuid == null || uuid.isEmpty ? entry.opUuid : uuid;
    }
    if (entry.opType == 'visit_checkout') {
      final uuid = payload['uuid']?.toString();
      if (uuid != null && uuid.isNotEmpty) return uuid;
      final name = payload['name']?.toString();
      if (name != null && name.isNotEmpty) return name;
      return null;
    }
    for (final key in const ['store_visit', 'visit']) {
      final value = payload[key]?.toString();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  String _messageForBlocker(SyncOutboxEntry blocker, String? fallback) {
    final existing = (blocker.lastError ?? '').trim();
    if (existing.startsWith('Ditahan:')) return existing;
    final label = blocker.serverName ?? blocker.opUuid;
    final head = 'Ditahan: ${blocker.opType} $label belum berhasil sinkron.';
    if (existing.isEmpty) {
      return '$head ${fallback ?? 'menunggu diproses ulang.'}';
    }
    if (fallback != null &&
        fallback.isNotEmpty &&
        !existing.contains(fallback)) {
      return '$head $fallback $existing';
    }
    return '$head $existing';
  }

  Future<void> _applyHolds(OwnerScope owner, List<_OutboxHold> holds) async {
    for (final hold in holds) {
      final entry = hold.entry;
      if (entry.status != 'pending') continue;
      if (entry.lastError == hold.message) continue;
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        lastError: Value(hold.message),
      );
    }
  }

  Future<_PushBatchOutcome> _pushBatch(
    List<SyncOutboxEntry> entries, {
    required OwnerScope owner,
    required int maxRetries,
    required String syncUuid,
  }) async {
    final operations = <Map<String, dynamic>>[];
    final entriesByUuid = <String, SyncOutboxEntry>{};
    String? networkError;

    for (final entry in entries) {
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        await _markRetry(entry, maxRetries, 'Payload operasi rusak.');
        continue;
      }
      final photoField = _photoPayloadField(entry.opType);
      if (entry.photoBytes != null &&
          (entry.uploadedPhotoUrl == null || entry.uploadedPhotoUrl!.isEmpty)) {
        try {
          final url = await _api.uploadPrivateFile(
            entry.photoBytes!,
            filename: entry.attachmentName ?? '${entry.opUuid}.jpg',
          );
          await _db.updateOutboxEntry(
            entry.opUuid,
            owner: owner,
            uploadedPhotoUrl: Value(url),
          );
          payload[photoField] = url;
        } on ApiException catch (e) {
          networkError ??= e.isNetwork ? e.message : null;
          await _markRetry(entry, maxRetries, e.message);
          continue;
        } catch (e) {
          await _markRetry(entry, maxRetries, e.toString());
          continue;
        }
      } else if (entry.uploadedPhotoUrl != null &&
          entry.uploadedPhotoUrl!.isNotEmpty) {
        payload[photoField] ??= entry.uploadedPhotoUrl;
      }
      operations.add({
        'op_uuid': entry.opUuid,
        'type': entry.opType,
        'owner_user': owner.user,
        'owner_server': owner.server,
        'payload': payload,
      });
      entriesByUuid[entry.opUuid] = entry;
    }

    if (operations.isEmpty) {
      return _PushBatchOutcome(networkError: networkError);
    }

    SyncPushResult result;
    try {
      result = await _api.syncPush(operations, syncUuid: syncUuid);
    } on ApiException catch (e) {
      for (final entry in entriesByUuid.values) {
        await _markRetry(entry, maxRetries, e.message);
      }
      return _PushBatchOutcome(
        networkError: e.message,
        processed: entriesByUuid.length,
        apiFailure: true,
      );
    } catch (e) {
      for (final entry in entriesByUuid.values) {
        await _markRetry(entry, maxRetries, e.toString());
      }
      return _PushBatchOutcome(
        networkError: e.toString(),
        processed: entriesByUuid.length,
        apiFailure: true,
      );
    }

    final byUuid = {for (final row in result.results) row.opUuid: row};
    for (final op in operations) {
      final uuid = op['op_uuid'] as String;
      final entry = entriesByUuid[uuid];
      if (entry == null) continue;
      final opResult = byUuid[uuid];
      if (opResult == null) {
        await _markRetry(
          entry,
          maxRetries,
          'Tidak ada respons untuk operasi ini.',
        );
        continue;
      }
      final decisionData = opResult.data?['queue_decision'];
      if (!opResult.isSuccess &&
          !opResult.isConflict &&
          decisionData is Map) {
        final decision = QueueDecision.fromJson(
          Map<String, dynamic>.from(decisionData),
        );
        if (decision.isFinalDecision) {
          await _archiveEntryForDecision(owner, entry, decision);
          continue;
        }
      }
      if (opResult.isSuccess) {
        final order = opResult.orderResult?.order;
        final data = opResult.data;
        final serverName = _extractServerName(order, data);
        await _db.updateOutboxEntry(
          uuid,
          owner: owner,
          status: const Value('synced'),
          serverName: Value(serverName),
          lastError: const Value(null),
          nextAttemptAt: const Value(null),
          conflictJson: const Value(null),
        );
        if (order != null && order.name.isNotEmpty) {
          await _db.cacheOrders([order], owner: owner);
        } else if (entry.opType.startsWith('visit') && data != null) {
          try {
            final visit = Visit.fromJson(data);
            if (visit.name.isNotEmpty) {
              await _db.cacheVisits([visit], owner: owner);
            }
          } catch (_) {}
        }
      } else if (opResult.isConflict) {
        final serverOrder = opResult.orderResult?.order;
        final conflictData = opResult.data;
        final conflictName = _extractServerName(serverOrder, conflictData);
        await _db.updateOutboxEntry(
          uuid,
          owner: owner,
          status: const Value('conflict'),
          serverName: Value(conflictName),
          lastError: Value(opResult.message),
          conflictJson: Value(
            opResult.data == null ? null : jsonEncode(opResult.data),
          ),
          nextAttemptAt: const Value(null),
        );
        if (serverOrder != null && serverOrder.name.isNotEmpty) {
          await _db.cacheOrders([serverOrder], owner: owner);
        }
      } else if (_shouldMarkReview(entry, opResult)) {
        final isRejectedNote =
            entry.opType == 'canvass_invoice' ||
            entry.opType == 'canvass_return';
        await _db.updateOutboxEntry(
          uuid,
          owner: owner,
          status: const Value('review'),
          lastError: Value(
            opResult.message ??
                (isRejectedNote
                    ? 'Nota canvass ditolak server. Perlu review supervisor.'
                    : 'Pembayaran melebihi sisa yang dapat dibayar. Perlu review.'),
          ),
          nextAttemptAt: const Value(null),
        );
      } else {
        await _markRetry(
          entry,
          maxRetries,
          opResult.message ?? 'Operasi gagal.',
        );
      }
    }

    return _PushBatchOutcome(
      result: result,
      networkError: networkError,
      processed: entriesByUuid.length,
    );
  }

  bool _shouldMarkReview(
    SyncOutboxEntry entry,
    SyncOperationResult result,
  ) {
    if (entry.opType == 'payment_entry_draft' ||
        entry.opType == 'canvass_payment') {
      return result.errorCode == 'payment_exceeds_available';
    }
    if (entry.opType == 'canvass_invoice' ||
        entry.opType == 'canvass_return') {
      return result.status == 'failed';
    }
    return false;
  }

  String? _extractServerName(SalesOrder? order, Map<String, dynamic>? data) =>
      order?.name ??
      (data?['order'] as Map?)?['name']?.toString() ??
      (data?['payment'] as Map?)?['name']?.toString() ??
      (data?['invoice'] as Map?)?['name']?.toString() ??
      (data?['stock_entry'] as Map?)?['name']?.toString() ??
      (data?['session'] as Map?)?['name']?.toString() ??
      data?['name']?.toString();

  Future<Map<String, String>> _buildVisitMapping(
    OwnerScope owner,
    List<SyncOutboxEntry> entries,
    SyncPushResult? result,
  ) async {
    if (result == null) return const {};
    final byUuid = {for (final row in result.results) row.opUuid: row};
    final mapping = <String, String>{};
    for (final entry in entries) {
      final opResult = byUuid[entry.opUuid];
      if (opResult == null || !opResult.isSuccess) continue;
      final serverName = _extractServerName(null, opResult.data);
      if (serverName == null || serverName.isEmpty) continue;
      final localUuid = _payloadUuid(entry.payloadJson) ?? entry.opUuid;
      if (serverName == localUuid) continue;
      mapping[localUuid] = serverName;
      if (entry.opUuid != localUuid) mapping[entry.opUuid] = serverName;
      await _db.removeCachedVisit(localUuid, owner: owner);
      if (entry.opUuid != localUuid) {
        await _db.removeCachedVisit(entry.opUuid, owner: owner);
      }
    }
    return mapping;
  }

  String? _payloadUuid(String payloadJson) {
    try {
      final payload = Map<String, dynamic>.from(jsonDecode(payloadJson) as Map);
      final uuid = payload['uuid']?.toString();
      return uuid == null || uuid.isEmpty ? null : uuid;
    } catch (_) {
      return null;
    }
  }

  Future<void> _remapVisitReferences(
    OwnerScope owner,
    Map<String, String> mapping,
  ) async {
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: const ['pending', 'failed', 'review'],
    );
    for (final entry in entries) {
      if (entry.opType == 'visit_checkin') continue;
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        continue;
      }
      var changed = false;
      for (final key in const ['store_visit', 'visit']) {
        final value = payload[key]?.toString();
        if (value != null && mapping.containsKey(value)) {
          payload[key] = mapping[value];
          changed = true;
        }
      }
      if (entry.opType == 'visit_checkout') {
        final name = payload['name']?.toString();
        if (name != null && mapping.containsKey(name)) {
          payload['name'] = mapping[name];
          changed = true;
        }
        final uuid = payload['uuid']?.toString();
        if (uuid != null && mapping.containsKey(uuid)) {
          payload['name'] = mapping[uuid];
          payload.remove('uuid');
          changed = true;
        }
      }
      if (!changed) continue;
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        payloadJson: Value(jsonEncode(payload)),
      );
    }
  }

  Future<void> _writeSyncLog(
    SyncPushResult result, {
    required String syncUuid,
    String? deviceId,
    String? appVersion,
  }) async {
    final failedTotal = result.failed + result.conflict;
    final status = failedTotal == 0
        ? 'Success'
        : (result.succeeded > 0 ? 'Partial' : 'Failed');
    try {
      await _api.syncLog({
        'sync_uuid': syncUuid,
        'device_id': ?deviceId,
        'app_version': ?appVersion,
        'sync_type': 'Push',
        'status': status,
        'total_records': result.total,
        'success_records': result.succeeded,
        'failed_records': result.failed,
        'conflicts': result.conflict,
      });
    } catch (_) {
      // Sync Log bersifat best-effort; hasil lokal sudah tersimpan.
    }
  }

  Future<void> _markRetry(
    SyncOutboxEntry entry,
    int maxRetries,
    String message,
  ) async {
    final owner = _requireOwner();
    final attempts = entry.attempts + 1;
    if (attempts >= maxRetries) {
      await _db.updateOutboxEntry(
        entry.opUuid,
        owner: owner,
        status: const Value('failed'),
        attempts: Value(attempts),
        lastError: Value(message),
        nextAttemptAt: const Value(null),
      );
      return;
    }
    final exponent = math.min(attempts - 1, 5);
    final delayMinutes = math.min(30, 1 << exponent);
    await _db.updateOutboxEntry(
      entry.opUuid,
      owner: owner,
      status: const Value('pending'),
      attempts: Value(attempts),
      lastError: Value(message),
      nextAttemptAt: Value(DateTime.now().add(Duration(minutes: delayMinutes))),
    );
  }

  Future<void> retryEntry(String opUuid) async {
    final owner = _requireOwner();
    await _db.updateOutboxEntry(
      opUuid,
      owner: owner,
      status: const Value('pending'),
      attempts: const Value(0),
      lastError: const Value(null),
      nextAttemptAt: const Value(null),
      conflictJson: const Value(null),
    );
  }

  Map<String, dynamic> _decodePayload(String raw) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return {'value': decoded};
    } catch (_) {
      return {'raw': raw};
    }
  }

  Future<void> _recordQueueAction({
    required String action,
    required SyncOutboxEntry entry,
    String? reason,
    bool includeServerValue = false,
  }) async {
    final owner = _requireOwner();
    final actionUuid = const Uuid().v4();
    final serverValue =
        includeServerValue &&
            entry.conflictJson != null &&
            entry.conflictJson!.trim().isNotEmpty
        ? _decodePayload(entry.conflictJson!)
        : null;
    final payload = <String, dynamic>{
      'action_uuid': actionUuid,
      'action': action,
      'op_type': entry.opType,
      'op_uuid': entry.opUuid,
      'reason': ?reason,
      'acted_at': DateTime.now().toIso8601String(),
      'local_value': _decodePayload(entry.payloadJson),
      'server_value': ?serverValue,
      if (entry.serverName != null && entry.serverName!.isNotEmpty)
        'server_reference': entry.serverName,
    };
    final inserted = await enqueue(
      opType: queueActionOpType,
      payload: payload,
      opUuid: actionUuid,
    );
    if (!inserted) {
      throw StateError('Gagal mencatat aksi antrean.');
    }
    await _db.updateOutboxEntry(
      actionUuid,
      owner: owner,
      status: const Value('pending'),
    );
  }

  Future<void> resolveConflictWithServer(
    String opUuid, {
    String? reason,
  }) async {
    final owner = _requireOwner();
    final entries = await _db.getOutboxEntries(owner: owner);
    final entry = entries.where((e) => e.opUuid == opUuid).firstOrNull;
    if (entry == null) {
      throw StateError('Antrean tidak ditemukan.');
    }
    final trimmedReason = (reason ?? '').trim();
    await _recordQueueAction(
      action: 'use_server',
      entry: entry,
      reason: trimmedReason.isEmpty ? 'Gunakan data server' : trimmedReason,
      includeServerValue: true,
    );
    await _db.updateOutboxEntry(
      opUuid,
      owner: owner,
      status: const Value('synced'),
      lastError: const Value(null),
      conflictJson: const Value(null),
      nextAttemptAt: const Value(null),
      serverName: Value(entry.serverName),
    );
    final serverName = entry.serverName;
    if (entry.opType == 'visit_checkin' &&
        serverName != null &&
        serverName.isNotEmpty) {
      final localUuid = _payloadUuid(entry.payloadJson) ?? entry.opUuid;
      if (serverName != localUuid) {
        await _db.removeCachedVisit(localUuid, owner: owner);
        if (entry.opUuid != localUuid) {
          await _db.removeCachedVisit(entry.opUuid, owner: owner);
        }
        await _remapVisitReferences(owner, {
          localUuid: serverName,
          if (entry.opUuid != localUuid) entry.opUuid: serverName,
        });
      }
    }
  }

  Future<void> discardEntry(String opUuid, {String? reason}) async {
    final owner = _requireOwner();
    final entries = await _db.getOutboxEntries(owner: owner);
    final entry = entries.where((e) => e.opUuid == opUuid).firstOrNull;
    if (entry == null) {
      throw StateError('Antrean tidak ditemukan.');
    }
    if (!canDiscardOutboxEntry(entry.opType)) {
      throw StateError(
        'Antrean ${entry.opType} tidak boleh dibuang dari HP. '
        'Gunakan Kirim Ulang atau Perlu Review.',
      );
    }
    final trimmedReason = (reason ?? '').trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Alasan pembuangan wajib diisi.');
    }
    await _recordQueueAction(
      action: 'discard',
      entry: entry,
      reason: trimmedReason,
    );
    await _db.deleteOutboxEntry(opUuid, owner: owner);
  }

  Future<void> markForReview(String opUuid, {String? reason}) async {
    final owner = _requireOwner();
    final entries = await _db.getOutboxEntries(owner: owner);
    final entry = entries.where((e) => e.opUuid == opUuid).firstOrNull;
    if (entry == null) {
      throw StateError('Antrean tidak ditemukan.');
    }
    final trimmedReason = (reason ?? '').trim();
    final message = trimmedReason.isNotEmpty
        ? trimmedReason
        : (entry.lastError ?? 'Ditandai perlu review.');
    await _db.updateOutboxEntry(
      opUuid,
      owner: owner,
      status: const Value('review'),
      lastError: Value(message),
      nextAttemptAt: const Value(null),
    );
  }

  Future<SyncOutboxEntry?> entryByUuid(String opUuid) async {
    final owner = _requireOwner();
    final entries = await _db.getOutboxEntries(owner: owner);
    return entries.where((e) => e.opUuid == opUuid).firstOrNull;
  }

  Future<List<SyncOutboxEntry>> outboxEntries() =>
      _db.getOutboxEntries(owner: _requireOwner());

  Future<int> pendingCount() => _db.outboxCount(
    owner: _requireOwner(),
    statuses: const ['pending', 'failed'],
  );

  Future<int> conflictCount() =>
      _db.outboxCount(owner: _requireOwner(), statuses: const ['conflict']);
}

final syncRepositoryProvider = Provider<SyncRepository>(
  (ref) => SyncRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  ),
);
