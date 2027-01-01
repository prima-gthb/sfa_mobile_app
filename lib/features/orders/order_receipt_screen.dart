import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/sales_order.dart';
import '../../core/printer/receipt_data.dart';
import '../../core/printer/receipt_print_panel.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'order_repository.dart';

class OrderReceiptScreen extends ConsumerStatefulWidget {
  const OrderReceiptScreen({
    super.key,
    required this.name,
    this.offline = false,
    this.initialOrder,
  });

  final String name;
  final bool offline;
  final SalesOrder? initialOrder;

  @override
  ConsumerState<OrderReceiptScreen> createState() => _OrderReceiptScreenState();
}

class _OrderReceiptScreenState extends ConsumerState<OrderReceiptScreen> {
  late Future<SalesOrder> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<SalesOrder> _load() async {
    final initial = widget.initialOrder;
    if (initial != null) return initial;
    final repo = ref.read(orderRepositoryProvider);
    if (widget.offline) {
      final order = await repo.localOrder(widget.name);
      if (order == null) {
        throw StateError('Order offline tidak ditemukan di antrean sinkron.');
      }
      return order;
    }
    final outcome = await repo.detail(widget.name);
    return outcome.result.order;
  }

  bool _isEstimate(SalesOrder order) =>
      widget.offline ||
      order.workflowState == 'Offline' ||
      (order.status ?? '').toLowerCase() == 'estimasi';

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Cetak Bukti Pesanan 58 mm')),
      body: FutureBuilder<SalesOrder>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final order = snapshot.data!;
          final estimate = _isEstimate(order);
          final data = ReceiptData.fromSalesOrder(
            order,
            companyName: profile?.company,
            isEstimate: estimate,
            offlineUuid: estimate ? (order.customSfaUuid ?? order.name) : null,
          );
          return Column(
            children: [
              if (estimate)
                const InfoBanner(
                  text:
                      'Order offline — bukti pesanan berlabel ESTIMASI dan bukan faktur.',
                  icon: Icons.cloud_off_outlined,
                ),
              Expanded(
                child: ReceiptPrintPanel(
                  data: data,
                  successMessage: 'Bukti pesanan 58 mm dikirim ke printer.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
