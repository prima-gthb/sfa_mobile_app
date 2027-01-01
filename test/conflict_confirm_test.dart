import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/orders/order_repository.dart';
import 'package:sfa_mobile/features/orders/orders_screen.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';

import 'support/test_owner.dart';

class _FakeSyncController extends SyncController {
  _FakeSyncController(this.entries);
  final List<SyncOutboxEntry> entries;
  int resolveCalls = 0;

  @override
  SyncState build() => const SyncState(
    pendingCount: 0,
    failedCount: 0,
    conflictCount: 1,
    reviewCount: 0,
  );

  String? lastReason;

  @override
  Future<void> resolveConflict(String opUuid, {String? reason}) async {
    resolveCalls++;
    lastReason = reason;
  }
}

void main() {
  testWidgets(
    'Gunakan Data Server meminta konfirmasi sebelum membuang perubahan lokal',
    (tester) async {
      final entry = SyncOutboxEntry(
        ownerServer: testOwner.server,
        ownerUser: testOwner.user,
        opUuid: 'uid-conflict',
        opType: 'sales_order',
        payloadJson: jsonEncode({
          'uuid': 'uid-conflict',
          'customer': 'CUST-1',
          'items': [
            {'item_code': 'A1', 'qty': 1},
          ],
        }),
        status: 'conflict',
        attempts: 1,
        lastError:
            'Payload berbeda dengan dokumen server untuk uuid yang sama.',
        serverName: null,
        conflictJson: null,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        nextAttemptAt: null,
        photoBytes: null,
        attachmentName: null,
        uploadedPhotoUrl: null,
      );
      final sync = _FakeSyncController([entry]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncControllerProvider.overrideWith(() => sync),
            syncOutboxProvider.overrideWith((ref) async => [entry]),
            ordersProvider.overrideWith(
              (ref) async => const OrdersResult(orders: []),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: OrdersScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('useServerData-uid-conflict')));
      await tester.pumpAndSettle();
      expect(find.text('Gunakan Data Server?'), findsOneWidget);
      expect(
        find.textContaining('Perubahan lokal pada antrean ini akan dibuang'),
        findsOneWidget,
      );
      expect(sync.resolveCalls, 0);

      await tester.tap(find.byKey(const Key('confirmUseServerDataButton')));
      await tester.pumpAndSettle();
      expect(sync.resolveCalls, 1);
    },
  );
}
