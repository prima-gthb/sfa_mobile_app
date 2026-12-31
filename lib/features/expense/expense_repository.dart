import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/expense.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../sync/sync_repository.dart';

const _optionsCacheKey = 'expense_options_cache';
const _claimsCacheKey = 'expense_claims_cache';
const _pendingStatuses = ['pending', 'failed', 'review'];

class ExpenseRepository {
  ExpenseRepository(this._api, this._sync, this._db, this._owner);

  final SfaApi _api;
  final SyncRepository _sync;
  final AppDatabase _db;
  final OwnerScope? _owner;

  Future<ExpenseOptions> options() async {
    final owner = _owner;
    try {
      final result = await _api.expenseOptions();
      if (owner != null) {
        await _db.setKv(
          _optionsCacheKey,
          jsonEncode(result.toJson()),
          owner: owner,
        );
      }
      return result;
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      if (owner != null) {
        final raw = await _db.getKv(_optionsCacheKey, owner: owner);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map) {
              return ExpenseOptions.fromJson(
                Map<String, dynamic>.from(decoded),
              );
            }
          } catch (_) {}
        }
      }
      rethrow;
    }
  }

  Future<ExpenseClaimMutationResult> submitClaim({
    required String expenseType,
    required double amount,
    required DateTime expenseDate,
    String? description,
    String? remark,
    String? uuid,
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    final claimUuid = uuid ?? const Uuid().v4();
    final payload = <String, dynamic>{
      'uuid': claimUuid,
      'expense_type': expenseType,
      'amount': amount,
      'expense_date': expenseDate.toIso8601String().split('T').first,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      if (remark != null && remark.trim().isNotEmpty) 'remark': remark.trim(),
    };
    try {
      return await _api.createExpenseClaim(payload);
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _sync.enqueue(
        opType: 'expense_claim',
        payload: payload,
        opUuid: claimUuid,
      );
      final report = await _sync.pushOutbox(
        maxRetries: maxRetries,
        deviceId: deviceId,
        appVersion: appVersion,
      );
      final opResult = report.result?.results
          .where((row) => row.opUuid == claimUuid)
          .firstOrNull;
      if (opResult != null) {
        final data = opResult.data;
        ExpenseClaim? claim;
        if (data != null && data['claim'] is Map) {
          claim = ExpenseClaim.fromJson(
            Map<String, dynamic>.from(data['claim'] as Map),
          );
        } else if (data != null && data.isNotEmpty) {
          claim = ExpenseClaim.fromJson(Map<String, dynamic>.from(data));
        }
        return ExpenseClaimMutationResult(
          status: opResult.status,
          claim: claim,
          message: opResult.message,
        );
      }
      return ExpenseClaimMutationResult(
        status: 'pending',
        message:
            report.networkError ??
            'Pengajuan biaya tersimpan offline dan akan disinkronkan.',
      );
    }
  }

  Future<List<ExpenseClaim>> listClaims({int limit = 50}) async {
    final owner = _owner;
    List<ExpenseClaim> serverClaims = const [];
    try {
      serverClaims = await _api.listExpenseClaims(limit: limit);
      if (owner != null) {
        await _db.setKv(
          _claimsCacheKey,
          jsonEncode(serverClaims.map((e) => e.toJson()).toList()),
          owner: owner,
        );
      }
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      if (owner != null) {
        final raw = await _db.getKv(_claimsCacheKey, owner: owner);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              serverClaims = decoded
                  .whereType<Map>()
                  .map(
                    (e) => ExpenseClaim.fromJson(
                      Map<String, dynamic>.from(e),
                    ),
                  )
                  .toList();
            }
          } catch (_) {}
        }
      }
    }
    if (owner == null) return serverClaims;
    final pending = await _pendingClaims(owner);
    if (pending.isEmpty) return serverClaims;
    final seen = serverClaims.map((e) => e.uuid).whereType<String>().toSet();
    final merged = [
      ...pending.where((e) => !seen.contains(e.uuid)),
      ...serverClaims,
    ];
    merged.sort((a, b) {
      final at = a.postingDate ?? DateTime(0);
      final bt = b.postingDate ?? DateTime(0);
      return bt.compareTo(at);
    });
    return merged;
  }

  Future<List<ExpenseClaim>> _pendingClaims(OwnerScope owner) async {
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: _pendingStatuses,
    );
    final claims = <ExpenseClaim>[];
    for (final entry in entries) {
      if (entry.opType != 'expense_claim') continue;
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        payload = const {};
      }
      final expenseType = payload['expense_type']?.toString() ?? '';
      final amount = (payload['amount'] as num?)?.toDouble() ?? 0;
      final rawDate = payload['expense_date']?.toString();
      final date = DateTime.tryParse(rawDate ?? '') ?? entry.createdAt;
      final line = ExpenseClaimLine(
        expenseDate: date,
        expenseType: expenseType,
        amount: amount,
        description: payload['description']?.toString(),
      );
      final statusLabel = switch (entry.status) {
        'failed' => 'Gagal sinkron',
        'review' => 'Perlu ditinjau',
        _ => 'Menunggu sinkron',
      };
      claims.add(
        ExpenseClaim(
          name: entry.opUuid,
          uuid: entry.opUuid,
          postingDate: date,
          totalClaimedAmount: amount,
          approvalStatus: statusLabel,
          status: entry.status,
          remark: payload['remark']?.toString(),
          expenses: [line],
          pendingSync: true,
        ),
      );
    }
    return claims;
  }
}
