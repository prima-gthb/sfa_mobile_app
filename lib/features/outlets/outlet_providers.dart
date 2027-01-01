import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/outlet.dart';
import '../../core/models/outlet_history.dart';
import '../../core/models/submission.dart';
import 'outlet_repository.dart';

final outletsQueryProvider =
    FutureProvider.autoDispose.family<OutletsResult, String>((ref, query) {
  return ref.watch(outletRepositoryProvider).getOutlets(search: query);
});

final outletDetailProvider =
    FutureProvider.autoDispose.family<OutletDetail, String>((ref, customer) {
  return ref.watch(outletRepositoryProvider).getOutletDetail(customer);
});

final outletHistoryProvider =
    FutureProvider.autoDispose.family<OutletHistory, String>((ref, customer) {
  return ref.watch(outletRepositoryProvider).history(customer);
});


final outletRequestsProvider =
    FutureProvider.autoDispose<List<SubmissionItem>>((ref) {
  return ref.watch(outletRepositoryProvider).requestList();
});

final geoTagRequestsProvider =
    FutureProvider.autoDispose<List<SubmissionItem>>((ref) {
  return ref.watch(outletRepositoryProvider).geoTagList();
});
