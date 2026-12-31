import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/models/expense.dart';
import '../../core/providers.dart';
import '../sync/sync_repository.dart';
import 'expense_repository.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(
    ref.watch(sfaApiProvider),
    ref.watch(syncRepositoryProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  );
});

final expenseOptionsProvider = FutureProvider.autoDispose<ExpenseOptions>((ref) {
  return ref.watch(expenseRepositoryProvider).options();
});

final expenseClaimsProvider = FutureProvider.autoDispose<List<ExpenseClaim>>((ref) {
  return ref.watch(expenseRepositoryProvider).listClaims();
});
