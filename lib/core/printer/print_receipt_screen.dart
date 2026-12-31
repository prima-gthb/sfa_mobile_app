import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/canvass/canvass_providers.dart';
import '../widgets/common.dart';
import 'receipt_data.dart';
import 'receipt_print_panel.dart';

class PrintReceiptScreen extends ConsumerWidget {
  const PrintReceiptScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(canvassInvoiceDetailProvider(name));
    final profile = ref.watch(authControllerProvider).profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Cetak Nota 58 mm')),
      body: invoiceAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(canvassInvoiceDetailProvider(name)),
        ),
        data: (invoice) => ReceiptPrintPanel(
          data: ReceiptData.fromInvoice(invoice, companyName: profile?.company),
        ),
      ),
    );
  }
}
