import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/models/supervision.dart';

final dashboardProvider =
    FutureProvider.autoDispose.family<DashboardData, String>((ref, period) {
  return ref.watch(sfaApiProvider).dashboardMe(period: period);
});
