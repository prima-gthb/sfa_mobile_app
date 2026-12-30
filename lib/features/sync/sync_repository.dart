import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/sync.dart';
import '../../core/models/visit.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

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

class SyncRepository {
  SyncRepository(this._api, this._db, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;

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
    final data = await _api.syncPull();
    final syncedAt = data.syncedAt ?? DateTime.now();
    await _db.cacheCatalogItems(
      data.items,
      owner: owner,
      syncedAt: syncedAt,
      replace: fullCatalogRefresh,
    );
    await _db.cacheWarehouses(
      data.warehouses,
      owner: owner,
      syncedAt: syncedAt,
    );
    await _db.cacheStockSnapshots(
      data.stockSnapshot,
      owner: owner,
      syncedAt: syncedAt,
    );
    if (data.customers.isNotEmpty) {
      await _db.cacheOutlets(data.customers, owner: owner);
    }
    if (data.salesOrders.isNotEmpty) {
      await _db.cacheOrders(data.salesOrders, owner: owner, syncedAt: syncedAt);
    }
    if (fullCatalogRefresh) {
      await _db.setKv(catalogFullRefreshPendingKey, '0', owner: owner);
    }
    await _markOfflineOrdersWithDisabledItems(owner);
    await _db.setKv(
      'sync_masters_at',
      syncedAt.toIso8601String(),
      owner: owner,
    );
    return data;
  }

  Future<void> _markOfflineOrdersWithDisabledItems(OwnerScope owner) async {
    final catalog = await _db.getCachedCatalogItems(owner: owner);
    final disabled = {
      for (final item in catalog)
        if (item.disabled) item.itemCode,
    };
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
    final due = await _db.getDueOutboxEntries(DateTime.now(), owner: owner);
    if (due.isEmpty) return const SyncPushReport();
    final operations = <Map<String, dynamic>>[];
    final entriesByUuid = <String, SyncOutboxEntry>{};
    String? networkError;

    for (final entry in due) {
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        await _markRetry(entry, maxRetries, 'Payload operasi rusak.');
        continue;
      }
      if (entry.photoBytes != null &&
          (entry.uploadedPhotoUrl == null || entry.uploadedPhotoUrl!.isEmpty)) {
        try {
          final url = await _api.client.uploadFile(
            entry.photoBytes!,
            filename: entry.attachmentName ?? '${entry.opUuid}.jpg',
          );
          await _db.updateOutboxEntry(
            entry.opUuid,
            owner: owner,
            uploadedPhotoUrl: Value(url),
          );
          payload['photo'] = url;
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
        payload['photo'] ??= entry.uploadedPhotoUrl;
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
      return SyncPushReport(networkError: networkError);
    }

    final syncUuid = const Uuid().v4();
    SyncPushResult result;
    try {
      result = await _api.syncPush(operations, syncUuid: syncUuid);
    } on ApiException catch (e) {
      for (final entry in entriesByUuid.values) {
        await _markRetry(entry, maxRetries, e.message);
      }
      return SyncPushReport(
        networkError: e.message,
        entriesProcessed: entriesByUuid.length,
      );
    } catch (e) {
      for (final entry in entriesByUuid.values) {
        await _markRetry(entry, maxRetries, e.toString());
      }
      return SyncPushReport(
        networkError: e.toString(),
        entriesProcessed: entriesByUuid.length,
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
      if (opResult.isSuccess) {
        final order = opResult.orderResult?.order;
        final data = opResult.data;
        final serverName =
            order?.name ??
            (data?['order'] as Map?)?['name']?.toString() ??
            (data?['payment'] as Map?)?['name']?.toString() ??
            (data?['invoice'] as Map?)?['name']?.toString() ??
            (data?['stock_entry'] as Map?)?['name']?.toString() ??
            (data?['session'] as Map?)?['name']?.toString() ??
            data?['name']?.toString();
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
        final conflictName =
            serverOrder?.name ??
            (conflictData?['order'] as Map?)?['name']?.toString() ??
            (conflictData?['payment'] as Map?)?['name']?.toString() ??
            (conflictData?['invoice'] as Map?)?['name']?.toString() ??
            (conflictData?['stock_entry'] as Map?)?['name']?.toString() ??
            (conflictData?['session'] as Map?)?['name']?.toString();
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
      } else {
        await _markRetry(
          entry,
          maxRetries,
          opResult.message ?? 'Operasi gagal.',
        );
      }
    }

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
    await _db.setKv(
      'sync_last_push_at',
      DateTime.now().toIso8601String(),
      owner: owner,
    );
    return SyncPushReport(result: result, entriesProcessed: operations.length);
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

  Future<void> resolveConflictWithServer(String opUuid) async {
    final owner = _requireOwner();
    final entries = await _db.getOutboxEntries(owner: owner);
    final entry = entries.where((e) => e.opUuid == opUuid).firstOrNull;
    await _db.updateOutboxEntry(
      opUuid,
      owner: owner,
      status: const Value('synced'),
      lastError: const Value(null),
      conflictJson: const Value(null),
      nextAttemptAt: const Value(null),
      serverName: Value(entry?.serverName),
    );
  }

  Future<void> discardEntry(String opUuid) =>
      _db.deleteOutboxEntry(opUuid, owner: _requireOwner());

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
