import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/models/sales_order.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../sync/outbox_policy.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_error_text.dart';
import 'order_providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final report = await ref.read(syncControllerProvider.notifier).syncNow();
    if (!context.mounted || report == null) return;
    final error = report.networkError;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppTokens.danger),
      );
    } else if (report.entriesProcessed == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Master data tersinkron. Tidak ada antrean transaksi.'),
        ),
      );
    } else {
      final result = report.result;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sinkron selesai: ${result?.succeeded ?? 0} berhasil, '
            '${result?.conflict ?? 0} konflik, ${result?.failed ?? 0} gagal.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncControllerProvider);
    final outboxAsync = ref.watch(syncOutboxProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => _syncNow(context, ref),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24, top: 8),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: syncState.lastError != null
                              ? AppTokens.warningSoft
                              : AppTokens.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: syncState.lastError != null
                                ? AppTokens.warningBorder
                                : AppTokens.primaryBorder,
                          ),
                        ),
                        child: Icon(
                          syncState.syncing
                              ? Icons.sync
                              : Icons.cloud_done_outlined,
                          size: 18,
                          color: syncState.lastError != null
                              ? AppTokens.warning
                              : AppTokens.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              syncState.syncing
                                  ? 'Menyinkronkan...'
                                  : 'Sinkronisasi Offline',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Pull ${formatDateTime(syncState.lastPullAt)} • '
                              'Push ${formatDateTime(syncState.lastPushAt)}',
                              style: theme.textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        key: const Key('syncNowButton'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: syncState.syncing
                            ? null
                            : () => _syncNow(context, ref),
                        child: const Text('Sinkron'),
                      ),
                    ],
                  ),
                  if (syncState.syncing) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(minHeight: 3),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusChip(
                        label: 'Pending ${syncState.pendingCount}',
                        tone: AppStatusTone.neutral,
                      ),
                      StatusChip(
                        label: 'Gagal ${syncState.failedCount}',
                        tone: AppStatusTone.danger,
                      ),
                      StatusChip(
                        label: 'Konflik ${syncState.conflictCount}',
                        tone: AppStatusTone.orange,
                      ),
                      StatusChip(
                        label: 'Review ${syncState.reviewCount}',
                        tone: AppStatusTone.warning,
                      ),
                    ],
                  ),
                  if (syncState.lastError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      friendlySyncErrorMessage(
                        status: 'failed',
                        technical: syncState.lastError,
                      ),
                      style: const TextStyle(
                        color: AppTokens.danger,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          outboxAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (error, _) => const SizedBox.shrink(),
            data: (entries) {
              final pending = entries
                  .where(
                    (e) => e.status != 'synced' && e.status != 'archived',
                  )
                  .toList();
              if (pending.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Antrean Sinkronisasi (${pending.length})',
                    trailing: StatusChip(
                      label: '${pending.length}',
                      tone: AppStatusTone.neutral,
                    ),
                  ),
                  for (final entry in pending) _OutboxTile(entry: entry),
                ],
              );
            },
          ),
          const SectionHeader(title: 'Order Saya'),
          ordersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(ordersProvider),
            ),
            data: (result) => Column(
              children: [
                if (result.fromCache)
                  InfoBanner(
                    text:
                        'Menampilkan cache — sinkron terakhir ${formatDateTime(result.syncedAt)}',
                    icon: Icons.cloud_off_outlined,
                  ),
                if (result.orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('Belum ada Sales Order.')),
                  ),
                for (final order in result.orders) _OrderTile(order: order),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final SalesOrder order;

  AppStatusTone _tone() {
    if (order.isClosed) return AppStatusTone.neutral;
    if (order.isDraft) return AppStatusTone.warning;
    return AppStatusTone.info;
  }

  @override
  Widget build(BuildContext context) {
    final tone = _tone();
    final icon = order.isClosed
        ? Icons.lock_outline
        : order.isDraft
        ? Icons.edit_note
        : Icons.receipt_long_outlined;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        onTap: () => context.push('/order/${Uri.encodeComponent(order.name)}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tone.border),
                ),
                child: Icon(icon, size: 18, color: tone.foreground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.customerName ?? order.customer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppTokens.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        order.name,
                        if (order.workflowState != null) order.workflowState!,
                      ].join(' • '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusChip(
                    label: order.isDraft ? 'Draft' : (order.status ?? '-'),
                    tone: tone,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatMoney(order.displayTotal, currency: order.currency),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.text,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutboxTile extends ConsumerWidget {
  const _OutboxTile({required this.entry});

  final SyncOutboxEntry entry;

  Map<String, dynamic> _payload() {
    try {
      return Map<String, dynamic>.from(jsonDecode(entry.payloadJson) as Map);
    } catch (_) {
      return const {};
    }
  }

  String _title(Map<String, dynamic> payload) {
    switch (entry.opType) {
      case 'sales_order_update':
        return 'Update Order ${payload['name'] ?? entry.serverName ?? ''}';
      case 'visit_checkin':
        return 'Check-in ${payload['customer'] ?? ''}';
      case 'visit_checkout':
        return 'Check-out ${payload['name'] ?? payload['uuid'] ?? ''}';
      case 'attendance_checkin':
        return 'Absen Masuk';
      case 'attendance_checkout':
        return 'Absen Pulang';
      case 'geo_tag':
        return 'Geo-tag ${payload['customer'] ?? ''}';
      case 'outlet_request':
        return 'Outlet Baru ${payload['prospect_name'] ?? ''}';
      case 'payment_entry_draft':
        return 'Draft Pembayaran ${payload['customer'] ?? ''}';
      case 'canvass_invoice':
        return 'Invoice Canvass ${payload['customer'] ?? ''}';
      case 'canvass_return':
        return 'Retur Canvass ${payload['return_against'] ?? ''}';
      case 'canvass_payment':
        return 'Bayar Canvass ${payload['sales_invoice'] ?? ''}';
      case queueActionOpType:
        final action = switch (payload['action']) {
          'discard' => 'Buang',
          'use_server' => 'Gunakan Data Server',
          'review' => 'Review',
          _ => 'Aksi Antrean',
        };
        return 'Aksi Antrean: $action ${payload['op_type'] ?? ''}';
    }
    final items = payload['items'];
    final count = items is List ? items.length : 0;
    return 'Draft Order ${payload['customer'] ?? ''} ($count item)';
  }

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _confirmUseServer(
    BuildContext context,
    SyncController controller,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gunakan Data Server?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isMoneyOutboxOpType(entry.opType)
                  ? 'Perubahan lokal pada antrean ini akan dibuang dan '
                        'diganti dengan data yang tersimpan di server. '
                        'Salinan data lokal tetap dikirim ke server untuk audit. '
                        'Tindakan ini tidak dapat dibatalkan.'
                  : 'Perubahan lokal pada antrean ini akan dibuang dan '
                        'diganti dengan data yang tersimpan di server. '
                        'Tindakan ini tidak dapat dibatalkan.',
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('useServerReasonField'),
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Alasan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirmUseServerDataButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Gunakan Data Server'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    if (confirmed == true && context.mounted) {
      await _runAction(
        context,
        () => controller.resolveConflict(
          entry.opUuid,
          reason: reason.isEmpty ? null : reason,
        ),
      );
    }
  }

  Future<void> _confirmReview(
    BuildContext context,
    SyncController controller,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tandai Perlu Review?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Antrean ini tidak dikirim sampai ditinjau. Data lokal tetap disimpan di HP.',
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('reviewReasonField'),
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirmReviewButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tandai'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    if (confirmed == true && context.mounted) {
      await _runAction(
        context,
        () => controller.markReview(
          entry.opUuid,
          reason: reason.isEmpty ? null : reason,
        ),
      );
    }
  }

  Future<void> _confirmDiscard(
    BuildContext context,
    SyncController controller,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Buang draft order?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Data lokal draft order akan dihapus. Alasan pembuangan wajib diisi dan dicatat ke server.',
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('discardReasonField'),
                controller: reasonController,
                onChanged: (_) => setDialogState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Alasan pembuangan (wajib)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('confirmDiscardButton'),
              onPressed: reasonController.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(dialogContext).pop(true),
              child: const Text('Buang'),
            ),
          ],
        ),
      ),
    );
    final reason = reasonController.text.trim();
    if (confirmed == true && context.mounted) {
      await _runAction(
        context,
        () => controller.discardEntry(entry.opUuid, reason: reason),
      );
    }
  }

  Widget? _printAction(BuildContext context) {
    if (entry.status == 'synced' ||
        entry.status == 'archived' ||
        !offlinePrintableOutboxOpTypes.contains(entry.opType)) {
      return null;
    }
    final isOrder = entry.opType == 'sales_order';
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        key: Key('outboxPrint-${entry.opUuid}'),
        onPressed: () => context.push(
          isOrder
              ? '/order-receipt/${Uri.encodeComponent(entry.opUuid)}?offline=1'
              : '/offline-receipt/${Uri.encodeComponent(entry.opUuid)}',
        ),
        icon: const Icon(Icons.print_outlined, size: 18),
        label: Text(
          isOrder ? 'Cetak 58 mm (ESTIMASI)' : 'Cetak 58 mm (OFFLINE)',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payload = _payload();
    final controller = ref.read(syncControllerProvider.notifier);
    final isHeld =
        entry.status == 'pending' &&
        (entry.lastError?.startsWith('Ditahan:') ?? false);
    final tone = isHeld
        ? AppStatusTone.orange
        : switch (entry.status) {
            'conflict' => AppStatusTone.orange,
            'failed' => AppStatusTone.danger,
            'review' => AppStatusTone.warning,
            _ => AppStatusTone.neutral,
          };
    final statusLabel = isHeld
        ? 'Ditahan'
        : switch (entry.status) {
            'conflict' => 'Konflik',
            'failed' => 'Gagal',
            'review' => 'Perlu Review',
            _ => 'Menunggu sinkron',
          };
    final showUseServer =
        entry.status == 'conflict' ||
        (entry.conflictJson != null && entry.conflictJson!.isNotEmpty);
    final printAction = _printAction(context);
    final compactOutlined = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
    );
    final compactText = TextButton.styleFrom(
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
    );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      color: tone == AppStatusTone.neutral
          ? AppTokens.surface
          : tone.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        side: BorderSide(
          color: tone == AppStatusTone.neutral ? AppTokens.border : tone.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tone == AppStatusTone.neutral
                        ? AppTokens.neutralSoft
                        : AppTokens.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: tone == AppStatusTone.neutral
                          ? AppTokens.border
                          : tone.border,
                    ),
                  ),
                  child: Icon(
                    switch (entry.status) {
                      'conflict' => Icons.compare_arrows,
                      'failed' => Icons.error_outline,
                      'review' => Icons.warning_amber_rounded,
                      _ => Icons.schedule_send,
                    },
                    size: 17,
                    color: tone.foreground,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _title(payload),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.text,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                StatusChip(label: statusLabel, tone: tone),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              [
                'Percobaan: ${entry.attempts}',
                if (entry.serverName != null)
                  entry.opType == 'sales_order'
                      ? 'Order server: ${entry.serverName}'
                      : 'Server: ${entry.serverName}',
                if (entry.nextAttemptAt != null)
                  'Coba lagi: ${formatDateTime(entry.nextAttemptAt)}',
                if (entry.opType == queueActionOpType &&
                    (payload['reason'] ?? '').toString().trim().isNotEmpty)
                  'Alasan: ${payload['reason']}',
              ].join(' • '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            ?printAction,
            if (entry.lastError != null && entry.lastError!.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                friendlySyncErrorMessage(
                  status: entry.status,
                  technical: entry.lastError,
                ),
                style: TextStyle(
                  color: tone == AppStatusTone.neutral
                      ? AppTokens.danger
                      : tone.foreground,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'Detail teknis',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppTokens.primaryDark,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        entry.lastError!,
                        style: TextStyle(
                          color: tone == AppStatusTone.neutral
                              ? AppTokens.danger
                              : tone.foreground,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                if (showUseServer)
                  FilledButton.tonal(
                    key: Key('useServerData-${entry.opUuid}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onPressed: () => _confirmUseServer(context, controller),
                    child: const Text('Gunakan Data Server'),
                  ),
                if (showUseServer &&
                    entry.serverName != null &&
                    entry.opType == 'sales_order')
                  OutlinedButton(
                    style: compactOutlined,
                    onPressed: () => context.push(
                      '/order/${Uri.encodeComponent(entry.serverName!)}',
                    ),
                    child: const Text('Lihat Order'),
                  ),
                OutlinedButton(
                  key: Key('retry-${entry.opUuid}'),
                  style: compactOutlined,
                  onPressed: () => _runAction(
                    context,
                    () => controller.retryEntry(entry.opUuid),
                  ),
                  child: const Text('Kirim Ulang'),
                ),
                if (entry.status != 'review')
                  OutlinedButton(
                    key: Key('markReview-${entry.opUuid}'),
                    style: compactOutlined,
                    onPressed: () => _confirmReview(context, controller),
                    child: const Text('Perlu Review'),
                  ),
                if (canDiscardOutboxEntry(entry.opType))
                  TextButton(
                    key: Key('discard-${entry.opUuid}'),
                    style: compactText,
                    onPressed: () => _confirmDiscard(context, controller),
                    child: const Text('Buang'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
