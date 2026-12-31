import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/printer/receipt_data.dart';
import '../../core/printer/receipt_print_panel.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'billing_providers.dart';

class PaymentReceiptScreen extends ConsumerWidget {
  const PaymentReceiptScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentAsync = ref.watch(paymentDraftDetailProvider(name));
    final profile = ref.watch(authControllerProvider).profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Cetak Bukti Pembayaran 58 mm')),
      body: paymentAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(paymentDraftDetailProvider(name)),
        ),
        data: (payment) => Column(
          children: [
            if (payment.receiptNo == null || payment.receiptNo!.isEmpty)
              const InfoBanner(
                text: 'Nomor bukti belum tersedia; sinkronkan pembayaran terlebih dahulu.',
                icon: Icons.sync_problem_outlined,
              )
            else
              InfoBanner(
                text: 'Nomor bukti resmi: ${payment.receiptNo}',
                icon: Icons.verified_outlined,
              ),
            Expanded(
              child: ReceiptPrintPanel(
                data: ReceiptData.fromPayment(
                  payment,
                  companyName: profile?.company,
                ),
                successMessage: 'Bukti pembayaran 58 mm dikirim ke printer.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
