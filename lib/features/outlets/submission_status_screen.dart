import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/models/submission.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../sync/sync_controller.dart';
import 'outlet_providers.dart';

class SubmissionStatusScreen extends ConsumerWidget {
  const SubmissionStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengajuan Saya'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'NOO'),
              Tab(text: 'Geo Tag'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _SubmissionTab(kind: SubmissionKind.outletRequest),
            _SubmissionTab(kind: SubmissionKind.geoTags),
          ],
        ),
      ),
    );
  }
}

class _SubmissionTab extends ConsumerWidget {
  const _SubmissionTab({required this.kind});

  final SubmissionKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remote = kind == SubmissionKind.outletRequest
        ? ref.watch(outletRequestsProvider)
        : ref.watch(geoTagRequestsProvider);
    final outbox = ref.watch(syncOutboxProvider).asData?.value ?? const <SyncOutboxEntry>[];
    final local = outbox
        .where(
          (entry) =>
              entry.opType == (kind == SubmissionKind.outletRequest
                  ? 'outlet_request'
                  : 'geo_tag') &&
              entry.status != 'synced' && entry.status != 'archived',
        )
        .map(_localItem)
        .toList();
    final remoteItems = remote.asData?.value ?? const <SubmissionItem>[];

    Future<void> refresh() async {
      if (kind == SubmissionKind.outletRequest) {
        ref.invalidate(outletRequestsProvider);
      } else {
        ref.invalidate(geoTagRequestsProvider);
      }
      ref.invalidate(syncOutboxProvider);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    if (remote.isLoading && local.isEmpty && remoteItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          if (remote.hasError)
            InfoBanner(
              title: 'Daftar server belum dapat dimuat',
              text: '${remote.error}',
              icon: Icons.cloud_off_outlined,
              tone: AppStatusTone.warning,
            ),
          if (local.isNotEmpty) ...[
            const _SectionLabel('Antrean Offline'),
            for (final item in local) _SubmissionCard(item: item),
          ],
          if (remoteItems.isNotEmpty) ...[
            if (local.isNotEmpty) const _SectionLabel('Dari Server'),
            for (final item in remoteItems) _SubmissionCard(item: item),
          ],
          if (local.isEmpty && remoteItems.isEmpty && !remote.hasError)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Belum ada pengajuan.')),
            ),
        ],
      ),
    );
  }

  SubmissionItem _localItem(SyncOutboxEntry entry) {
    Map<String, dynamic> payload;
    try {
      payload = Map<String, dynamic>.from(
        jsonDecode(entry.payloadJson) as Map,
      );
    } catch (_) {
      payload = const {};
    }
    final isNoo = entry.opType == 'outlet_request';
    final status = switch (entry.status) {
      'failed' => 'Gagal sinkron',
      'review' => 'Perlu Review',
      'conflict' => 'Konflik',
      _ => 'Menunggu sinkron',
    };
    final title = isNoo
        ? (payload['prospect_name']?.toString() ?? 'Outlet Baru')
        : (payload['customer']?.toString() ?? 'Geo Tag');
    final subtitle = isNoo
        ? [
            payload['address_line1']?.toString(),
            payload['city']?.toString(),
          ].whereType<String>().where((e) => e.isNotEmpty).join(', ')
        : [
            payload['request_type']?.toString(),
            if (payload['latitude'] is num && payload['longitude'] is num)
              '${(payload['latitude'] as num).toStringAsFixed(5)}, '
                  '${(payload['longitude'] as num).toStringAsFixed(5)}',
          ].whereType<String>().where((e) => e.isNotEmpty).join(' • ');
    return SubmissionItem(
      name: entry.opUuid,
      uuid: entry.opUuid,
      kind: kind,
      title: title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      status: status,
      createdAt: entry.createdAt,
      isLocal: true,
      localError: entry.lastError,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 12.5),
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.item});
  final SubmissionItem item;

  AppStatusTone _tone() => switch (item.status.toLowerCase()) {
    'approved' => AppStatusTone.success,
    'rejected' => AppStatusTone.danger,
    'pending' => AppStatusTone.warning,
    'menunggu sinkron' => AppStatusTone.info,
    'perlu review' || 'gagal sinkron' || 'konflik' => AppStatusTone.orange,
    _ => AppStatusTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final reviewNotes = item.reviewNotes?.trim() ?? '';
    final localError = item.localError?.trim() ?? '';
    final reviewedParts = [
      if (item.reviewedAt != null) formatDateTime(item.reviewedAt),
      if ((item.reviewedBy ?? '').trim().isNotEmpty) 'oleh ${item.reviewedBy}',
    ].join(' ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 13,
                  ),
                ),
                StatusChip(label: item.status, tone: _tone()),
              ],
            ),
            if ((item.subtitle ?? '').isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(item.subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 4),
            Text(
              item.isLocal
                  ? 'ID lokal: ${item.uuid ?? item.name}'
                  : 'Nomor: ${item.name}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (item.createdAt != null) ...[
              const SizedBox(height: 2),
              Text(
                'Diajukan ${formatDateTime(item.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (reviewNotes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Catatan review: $reviewNotes',
                style: const TextStyle(fontSize: 12, height: 1.35),
              ),
            ],
            if (reviewedParts.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Direview $reviewedParts',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (localError.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                localError,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppTokens.warning,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
