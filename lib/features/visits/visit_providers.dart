import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/today_route.dart';
import '../../core/models/visit.dart';
import 'visit_repository.dart';

final todayRouteProvider = FutureProvider.autoDispose<TodayRoute>((ref) {
  return ref.watch(visitRepositoryProvider).todayRoute();
});

final visitsProvider = FutureProvider.autoDispose<VisitsResult>((ref) {
  return ref.watch(visitRepositoryProvider).listVisits();
});

final visitDetailProvider =
    FutureProvider.autoDispose.family<Visit, String>((ref, name) {
  return ref.watch(visitRepositoryProvider).detail(name);
});

final activeVisitProvider = FutureProvider.autoDispose<Visit?>((ref) async {
  final result = await ref.watch(visitsProvider.future);
  for (final visit in result.visits) {
    if (visit.isCheckedIn) return visit;
  }
  return null;
});
