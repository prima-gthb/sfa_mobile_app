import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/models/sales_order.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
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
        SnackBar(content: Text(error), backgroundColor: Colors.red.shade700),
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
                      Icon(
                        syncState.syncing
                            ? Icons.sync
                            : Icons.cloud_done_outlined,
                        color: syncState.lastError != null
                            ? Colors.orange.shade800
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          syncState.syncing
                              ? 'Menyinkronkan...'
                              : 'Sinkronisasi Offline',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('syncNowButton'),
                        onPressed: syncState.syncing
                            ? null
                            : () => _syncNow(context, ref),
                        icon: const Icon(Icons.sync),
                        label: const Text('Sinkron'),
                      ),
                    ],
                  ),
                  if (syncState.syncing) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Pull terakhir: ${formatDateTime(syncState.lastPullAt)} • '
                    'Push terakhir: ${formatDateTime(syncState.lastPushAt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusChip(
                        label: 'Pending ${syncState.pendingCount}',
                        color: Colors.blueGrey,
                      ),
                      StatusChip(
                        label: 'Gagal ${syncState.failedCount}',
                        color: Colors.red,
                      ),
                      StatusChip(
                        label: 'Konflik ${syncState.conflictCount}',
                        color: Colors.deepOrange,
                      ),
                      StatusChip(
                        label: 'Review ${syncState.reviewCount}',
                        color: Colors.amber.shade800,
                      ),
                    ],
                  ),
                  if (syncState.lastError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      friendlySyncErrorMessage(
                        status: 'failed',
                        technical: syncState.lastError,
                      ),
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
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
                  .where((e) => e.status != 'synced')
                  .toList();
              if (pending.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      'Antrean Sinkronisasi (${pending.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  for (final entry in pending) _OutboxTile(entry: entry),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Order Saya',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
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

  @override
  Widget build(BuildContext context) {
    final statusColor = order.isClosed
        ? Colors.blueGrey
        : order.isDraft
        ? Colors.orange
        : Colors.green;
    return Card(
      child: ListTile(
        onTap: () => context.push('/order/${Uri.encodeComponent(order.name)}'),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(
            order.isClosed
                ? Icons.lock_outline
                : order.isDraft
                ? Icons.edit_note
                : Icons.receipt_long_outlined,
            color: statusColor,
          ),
        ),
        title: Text(
          order.customerName ?? order.customer,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            order.name,
            order.status ?? '-',
            if (order.workflowState != null) order.workflowState!,
            formatMoney(order.displayTotal, currency: order.currency),
          ].join(' • '),
        ),
        trailing: order.isDraft
            ? const StatusChip(label: 'Draft', color: Colors.orange)
            : StatusChip(label: order.status ?? '-', color: statusColor),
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
    }
    final items = payload['items'];
    final count = items is List ? items.length : 0;
    return 'Draft Order ${payload['customer'] ?? ''} ($count item)';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payload = _payload();
    final controller = ref.read(syncControllerProvider.notifier);
    final color = switch (entry.status) {
      'conflict' => Colors.deepOrange,
      'failed' => Colors.red,
      'review' => Colors.amber.shade800,
      _ => Colors.blueGrey,
    };
    final statusLabel = switch (entry.status) {
      'conflict' => 'Konflik',
      'failed' => 'Gagal',
      'review' => 'Perlu Review',
      _ => 'Menunggu sinkron',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(switch (entry.status) {
                  'conflict' => Icons.compare_arrows,
                  'failed' => Icons.error_outline,
                  'review' => Icons.warning_amber_rounded,
                  _ => Icons.schedule_send,
                }, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _title(payload),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                StatusChip(label: statusLabel, color: color),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                'Percobaan: ${entry.attempts}',
                if (entry.serverName != null)
                  'Order server: ${entry.serverName}',
                if (entry.nextAttemptAt != null)
                  'Coba lagi: ${formatDateTime(entry.nextAttemptAt)}',
              ].join(' • '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (entry.opType == 'sales_order' && entry.status != 'synced')
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: Key('outboxPrint-${entry.opUuid}'),
                  onPressed: () => context.push(
                    '/order-receipt/${Uri.encodeComponent(entry.opUuid)}?offline=1',
                  ),
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: const Text('Cetak 58 mm (ESTIMASI)'),
                ),
              ),
            if (entry.lastError != null && entry.lastError!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                friendlySyncErrorMessage(
                  status: entry.status,
                  technical: entry.lastError,
                ),
                style: TextStyle(color: color, fontSize: 12),
              ),
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'Detail teknis',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        entry.lastError!,
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                if (entry.status == 'conflict') ...[
                  FilledButton.tonal(
                    key: Key('useServerData-${entry.opUuid}'),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Gunakan Data Server?'),
                          content: const Text(
                            'Perubahan lokal pada antrean ini akan dibuang dan '
                            'diganti dengan data yang tersimpan di server. '
                            'Tindakan ini tidak dapat dibatalkan.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              key: const Key('confirmUseServerDataButton'),
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: const Text('Gunakan Data Server'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        await controller.resolveConflict(entry.opUuid);
                      }
                    },
                    child: const Text('Gunakan Data Server'),
                  ),
                  if (entry.serverName != null)
                    OutlinedButton(
                      onPressed: () => context.push(
                        '/order/${Uri.encodeComponent(entry.serverName!)}',
                      ),
                      child: const Text('Lihat Order'),
                    ),
                ] else ...[
                  FilledButton.tonal(
                    onPressed: () => controller.retryEntry(entry.opUuid),
                    child: const Text('Kirim Ulang'),
                  ),
                ],
                TextButton(
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Buang antrean ini?'),
                        content: const Text(
                          'Data lokal pada antrean akan dihapus. Order yang sudah ada di server tidak terpengaruh.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: const Text('Buang'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await controller.discardEntry(entry.opUuid);
                    }
                  },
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
