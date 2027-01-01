import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/printer/receipt_data.dart';
import '../../core/printer/receipt_print_panel.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'sync_repository.dart';

final offlineReceiptEntryProvider = FutureProvider.autoDispose
    .family<SyncOutboxEntry?, String>((ref, opUuid) async {
      return ref.watch(syncRepositoryProvider).entryByUuid(opUuid);
    });

class OfflineReceiptScreen extends ConsumerWidget {
  const OfflineReceiptScreen({super.key, required this.opUuid});

  final String opUuid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entryAsync = ref.watch(offlineReceiptEntryProvider(opUuid));
    final profile = ref.watch(authControllerProvider).profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Cetak 58 mm (OFFLINE)')),
      body: entryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(offlineReceiptEntryProvider(opUuid)),
        ),
        data: (entry) {
          if (entry == null) {
            return ErrorView(
              message:
                  'Antrean offline $opUuid tidak ditemukan di perangkat ini.',
              onRetry: () =>
                  ref.invalidate(offlineReceiptEntryProvider(opUuid)),
            );
          }
          Map<String, dynamic> payload;
          try {
            final decoded = jsonDecode(entry.payloadJson);
            payload = decoded is Map
                ? Map<String, dynamic>.from(decoded)
                : const {};
          } catch (_) {
            payload = const {};
          }
          final data = ReceiptData.fromOfflineOutbox(
            opType: entry.opType,
            opUuid: entry.opUuid,
            payload: payload,
            companyName: profile?.company,
          );
          return Column(
            children: [
              InfoBanner(
                text:
                    'Nota offline memakai UUID sementara ${entry.opUuid}. '
                    'Cocokkan UUID ini dengan custom_sfa_uuid saat sinkron.',
                icon: Icons.cloud_off_outlined,
              ),
              Expanded(
                child: ReceiptPrintPanel(
                  data: data,
                  successMessage: 'Nota offline 58 mm dikirim ke printer.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
