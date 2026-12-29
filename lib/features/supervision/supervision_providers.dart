import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/models/supervision.dart';
import 'supervision_repository.dart';

final supervisionRepositoryProvider = Provider<SupervisionRepository>((ref) {
  return SupervisionRepository(ref.watch(sfaApiProvider));
});

final supervisionSummaryProvider =
    FutureProvider.autoDispose.family<SupervisionSummary, String>((ref, period) {
  return ref.watch(supervisionRepositoryProvider).summary(period: period);
});

final supervisionTeamProvider =
    FutureProvider.autoDispose<SupervisionTeam>((ref) {
  return ref.watch(supervisionRepositoryProvider).team();
});

final supervisionCallsProvider =
    FutureProvider.autoDispose.family<SupervisionCalls, String>((ref, period) {
  return ref.watch(supervisionRepositoryProvider).calls(period: period);
});

final supervisionRoutesProvider =
    FutureProvider.autoDispose.family<SupervisionRoutes, String>((ref, period) {
  return ref.watch(supervisionRepositoryProvider).routes(period: period);
});

final supervisionAlertsProvider =
    FutureProvider.autoDispose.family<SupervisionAlertResult, String>((ref, period) {
  return ref.watch(supervisionRepositoryProvider).alerts(period: period);
});

final supervisionLocationProvider =
    FutureProvider.autoDispose.family<SupervisionLocation, String>((ref, date) {
  return ref
      .watch(supervisionRepositoryProvider)
      .location(date: date.isEmpty ? null : date);
});
