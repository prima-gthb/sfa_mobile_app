import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';
import 'order_create_screen.dart';
import 'order_providers.dart';

class OrderEditScreen extends ConsumerWidget {
  const OrderEditScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(orderDetailProvider(name));
    return detailAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Ubah Draft Sales Order')),
        body: ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(orderDetailProvider(name)),
        ),
      ),
      data: (outcome) {
        final order = outcome.result.order;
        if (!outcome.result.canEdit) {
          return Scaffold(
            appBar: AppBar(title: const Text('Ubah Draft Sales Order')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Sales Order ${order.name} tidak dapat diubah pada status '
                  '${order.workflowState ?? order.status ?? '-'}.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return OrderCreateScreen(
          customer: order.customer,
          customerName: order.customerName,
          editName: name,
          initialOrder: order,
        );
      },
    );
  }
}
