import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/credit.dart';
import 'order_repository.dart';

final ordersProvider = FutureProvider.autoDispose<OrdersResult>((ref) {
  return ref.watch(orderRepositoryProvider).listOrders();
});

final orderDetailProvider =
    FutureProvider.autoDispose.family<OrderDetailOutcome, String>((ref, name) {
  return ref.watch(orderRepositoryProvider).detail(name);
});

final creditStatusProvider =
    FutureProvider.autoDispose.family<CreditStatus, String>((ref, customer) {
  return ref.watch(orderRepositoryProvider).creditStatus(customer);
});
