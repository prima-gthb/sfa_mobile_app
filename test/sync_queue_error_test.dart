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
  @override
  SyncState build() => const SyncState(failedCount: 1);
}

void main() {
  testWidgets(
    'Antrean sinkron menampilkan pesan ramah dan detail teknis bisa dibuka',
    (tester) async {
      const technical = 'SocketException: Failed host lookup (timeout)';
      final entry = SyncOutboxEntry(
        ownerServer: testOwner.server,
        ownerUser: testOwner.user,
        opUuid: 'uid-failed',
        opType: 'sales_order',
        payloadJson: jsonEncode({
          'uuid': 'uid-failed',
          'customer': 'CUST-1',
          'items': [
            {'item_code': 'A1', 'qty': 1},
          ],
        }),
        status: 'failed',
        attempts: 5,
        lastError: technical,
        serverName: null,
        conflictJson: null,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        nextAttemptAt: null,
        photoBytes: null,
        attachmentName: null,
        uploadedPhotoUrl: null,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncControllerProvider.overrideWith(_FakeSyncController.new),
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

      expect(
        find.text(
          'Koneksi ke server terputus. Data akan dicoba lagi saat online.',
        ),
        findsOneWidget,
      );
      expect(find.text(technical), findsNothing);

      await tester.tap(find.text('Detail teknis'));
      await tester.pumpAndSettle();
      expect(find.text(technical), findsOneWidget);
    },
  );
}
