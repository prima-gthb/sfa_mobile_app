import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/db/owner_scope.dart';
import 'package:sfa_mobile/core/models/outlet.dart';

import 'support/test_owner.dart';

void main() {
  test('migrasi schema v2 ke v4 menambah disabled dan pemilik tanpa menghapus outbox', () async {
    final tempDir = await Directory.systemTemp.createTemp('sfa_migration_');
    addTearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });
    final file = File(p.join(tempDir.path, 'sfa_mobile.sqlite'));
    final db = AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          raw.execute('''
            CREATE TABLE cached_catalog_items (
              item_code TEXT NOT NULL PRIMARY KEY,
              item_name TEXT NOT NULL,
              item_group TEXT NULL,
              stock_uom TEXT NULL,
              sales_uom TEXT NULL,
              is_stock_item INTEGER NOT NULL CHECK ("is_stock_item" IN (0, 1)),
              has_batch_no INTEGER NOT NULL CHECK ("has_batch_no" IN (0, 1)),
              has_serial_no INTEGER NOT NULL CHECK ("has_serial_no" IN (0, 1)),
              image TEXT NULL,
              barcodes_json TEXT NOT NULL,
              uoms_json TEXT NOT NULL,
              synced_at INTEGER NOT NULL
            )
          ''');
          raw.execute('''
            CREATE TABLE kv_entries (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          raw.execute('''
            CREATE TABLE sync_outbox_entries (
              op_uuid TEXT NOT NULL PRIMARY KEY,
              op_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL,
              last_error TEXT NULL,
              server_name TEXT NULL,
              conflict_json TEXT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              next_attempt_at INTEGER NULL,
              photo_bytes BLOB NULL,
              attachment_name TEXT NULL,
              uploaded_photo_url TEXT NULL
            )
          ''');
          raw.execute('''
            INSERT INTO cached_catalog_items (
              item_code, item_name, item_group, stock_uom, sales_uom,
              is_stock_item, has_batch_no, has_serial_no, image,
              barcodes_json, uoms_json, synced_at
            ) VALUES (
              'A1', 'Kopi Bubuk', NULL, 'Nos', NULL,
              1, 0, 0, NULL, '[]', '[]', 1735689600
            )
          ''');
          raw.execute('''
            INSERT INTO sync_outbox_entries (
              op_uuid, op_type, payload_json, status, attempts,
              last_error, server_name, conflict_json, created_at, updated_at,
              next_attempt_at, photo_bytes, attachment_name, uploaded_photo_url
            ) VALUES (
              'uid-1', 'sales_order',
              '{"uuid":"uid-1","items":[{"item_code":"A1","qty":1}]}',
              'pending', 0, NULL, NULL, NULL, 1735689600, 1735689600,
              NULL, NULL, NULL, NULL
            )
          ''');
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(db.close);

    expect(db.schemaVersion, 6);
    // Baris lama belum berpemilik sampai diklaim oleh pemilik pertama yang login.
    expect(await db.getCachedCatalogItems(owner: testOwner), isEmpty);
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);

    await db.claimLegacyOwner(testOwner);

    final catalog = await db.getCachedCatalogItems(owner: testOwner);
    expect(catalog.single.itemCode, 'A1');
    expect(catalog.single.itemName, 'Kopi Bubuk');
    expect(catalog.single.disabled, isFalse);
    expect(await db.getKv(catalogFullRefreshPendingKey, owner: testOwner), '1');

    final outbox = await db.getOutboxEntries(owner: testOwner);
    expect(outbox.single.opUuid, 'uid-1');
    expect(outbox.single.opType, 'sales_order');
    expect(outbox.single.status, 'pending');
    expect(outbox.single.payloadJson, contains('"item_code":"A1"'));
    expect(outbox.single.ownerServer, testOwner.server);
    expect(outbox.single.ownerUser, testOwner.user);
  });

  test(
    'migrasi schema v3 ke v4 mempertahankan outbox dan cache per pemilik',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'sfa_migration_v3_',
      );
      addTearDown(() async {
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });
      final file = File(p.join(tempDir.path, 'sfa_mobile.sqlite'));
      final db = AppDatabase(
        NativeDatabase(
          file,
          setup: (raw) {
            raw.execute('''
            CREATE TABLE cached_orders (
              name TEXT NOT NULL PRIMARY KEY,
              uuid TEXT NULL,
              customer TEXT NULL,
              customer_name TEXT NULL,
              status TEXT NULL,
              workflow_state TEXT NULL,
              docstatus INTEGER NOT NULL,
              grand_total REAL NOT NULL,
              transaction_date INTEGER NULL,
              payload_json TEXT NOT NULL,
              synced_at INTEGER NOT NULL
            )
          ''');
            raw.execute('''
            CREATE TABLE kv_entries (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            raw.execute('''
            CREATE TABLE sync_outbox_entries (
              op_uuid TEXT NOT NULL PRIMARY KEY,
              op_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL,
              last_error TEXT NULL,
              server_name TEXT NULL,
              conflict_json TEXT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              next_attempt_at INTEGER NULL,
              photo_bytes BLOB NULL,
              attachment_name TEXT NULL,
              uploaded_photo_url TEXT NULL
            )
          ''');
            raw.execute('''
            INSERT INTO cached_orders (
              name, uuid, customer, customer_name, status, workflow_state,
              docstatus, grand_total, transaction_date, payload_json, synced_at
            ) VALUES (
              'SAL-ORD-0001', 'uid-1', 'CUST-1', 'Toko', 'Draft', NULL,
              0, 10000, 1735689600, '{"name":"SAL-ORD-0001"}', 1735689600
            )
          ''');
            raw.execute('''
            INSERT INTO kv_entries (key, value, updated_at)
            VALUES ('sync_masters_at', '2026-01-01T00:00:00.000Z', 1735689600)
          ''');
            raw.execute('''
            CREATE TABLE cached_stock_snapshots (
              item_code TEXT NOT NULL,
              warehouse TEXT NOT NULL,
              actual_qty REAL NOT NULL,
              reserved_qty REAL NOT NULL,
              available_qty REAL NOT NULL,
              projected_qty REAL NOT NULL,
              synced_at INTEGER NOT NULL,
              PRIMARY KEY (item_code, warehouse)
            )
          ''');
            raw.execute('''
            INSERT INTO cached_stock_snapshots (
              item_code, warehouse, actual_qty, reserved_qty, available_qty,
              projected_qty, synced_at
            ) VALUES ('A1', 'WH-A', 5, 1, 4, 4, 1735689600)
          ''');
            raw.execute('''
            INSERT INTO sync_outbox_entries (
              op_uuid, op_type, payload_json, status, attempts,
              last_error, server_name, conflict_json, created_at, updated_at,
              next_attempt_at, photo_bytes, attachment_name, uploaded_photo_url
            ) VALUES (
              'uid-1', 'sales_order', '{"uuid":"uid-1"}',
              'pending', 1, 'offline', NULL, NULL, 1735689600, 1735689600,
              NULL, NULL, NULL, NULL
            )
          ''');
            raw.execute('PRAGMA user_version = 3');
          },
        ),
      );
      addTearDown(db.close);

      expect(db.schemaVersion, 6);
      await db.claimLegacyOwner(testOwner);

      final outbox = await db.getOutboxEntries(owner: testOwner);
      expect(outbox, hasLength(1));
      expect(outbox.single.opUuid, 'uid-1');
      expect(outbox.single.attempts, 1);
      expect(outbox.single.lastError, 'offline');
      expect(await db.getKv('sync_masters_at', owner: testOwner), isNotNull);
      expect(await db.getCachedOrders(owner: testOwner), hasLength(1));
      final snapshots = await db.getCachedStockSnapshots(owner: testOwner);
      expect(snapshots.single.itemCode, 'A1');
      expect(snapshots.single.warehouse, 'WH-A');
      expect(snapshots.single.availableQty, 4);

      const otherOwner = OwnerScope(
        server: 'https://other.test',
        user: 'other@example.test',
      );
      expect(await db.getOutboxEntries(owner: otherOwner), isEmpty);
      await db.clearOwnerData(otherOwner);
      expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));
    },
  );

  test(
    'migrasi schema v4 ke v5 menambah cache detail tanpa menghapus antrean',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'sfa_migration_v4_',
      );
      addTearDown(() async {
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });
      final file = File(p.join(tempDir.path, 'sfa_mobile.sqlite'));
      final db = AppDatabase(
        NativeDatabase(
          file,
          setup: (raw) {
            raw.execute('''
            CREATE TABLE sync_outbox_entries (
              owner_server TEXT NOT NULL DEFAULT '',
              owner_user TEXT NOT NULL DEFAULT '',
              op_uuid TEXT NOT NULL,
              op_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL,
              last_error TEXT NULL,
              server_name TEXT NULL,
              conflict_json TEXT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              next_attempt_at INTEGER NULL,
              photo_bytes BLOB NULL,
              attachment_name TEXT NULL,
              uploaded_photo_url TEXT NULL,
              PRIMARY KEY (owner_server, owner_user, op_uuid)
            )
          ''');
            raw.execute('''
            INSERT INTO sync_outbox_entries (
              owner_server, owner_user, op_uuid, op_type, payload_json,
              status, attempts, created_at, updated_at
            ) VALUES (
              'https://example.test', 'sales@example.test', 'uid-1',
              'sales_order', '{"uuid":"uid-1"}', 'pending', 0,
              1735689600, 1735689600
            )
          ''');
            raw.execute('PRAGMA user_version = 4');
          },
        ),
      );
      addTearDown(db.close);

      expect(db.schemaVersion, 6);
      final outbox = await db.getOutboxEntries(owner: testOwner);
      expect(outbox, hasLength(1));
      expect(outbox.single.opUuid, 'uid-1');
      expect(await db.getCachedOutletDetail('CUST-1', owner: testOwner), isNull);
      expect(
        await db.getCachedTodayRoute(owner: testOwner, date: DateTime(2026, 2, 1)),
        isNull,
      );
      await db.cacheOutletDetail(
        const OutletDetail(
          outlet: Outlet(name: 'CUST-1', customerName: 'Toko Makmur'),
        ),
        owner: testOwner,
      );
      expect(
        (await db.getCachedOutletDetail('CUST-1', owner: testOwner))?.outlet.name,
        'CUST-1',
      );
    },
  );

  test(
    'migrasi schema v5 ke v6 menambah sync_cycle_id tanpa menghapus outlet dan antrean',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('sfa_migration_v5_');
      addTearDown(() async {
        if (tempDir.existsSync()) await tempDir.delete(recursive: true);
      });
      final file = File(p.join(tempDir.path, 'sfa_mobile.sqlite'));
      final db = AppDatabase(
        NativeDatabase(
          file,
          setup: (raw) {
            raw.execute('''
            CREATE TABLE cached_outlets (
              owner_server TEXT NOT NULL DEFAULT '',
              owner_user TEXT NOT NULL DEFAULT '',
              name TEXT NOT NULL,
              customer_name TEXT NOT NULL,
              territory TEXT NULL,
              mobile_no TEXT NULL,
              latitude REAL NULL,
              longitude REAL NULL,
              visit_frequency TEXT NULL,
              sales_person TEXT NULL,
              image TEXT NULL,
              default_price_list TEXT NULL,
              payment_terms TEXT NULL,
              synced_at INTEGER NOT NULL,
              PRIMARY KEY (owner_server, owner_user, name)
            )
          ''');
            raw.execute('''
            CREATE TABLE sync_outbox_entries (
              owner_server TEXT NOT NULL DEFAULT '',
              owner_user TEXT NOT NULL DEFAULT '',
              op_uuid TEXT NOT NULL,
              op_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL,
              last_error TEXT NULL,
              server_name TEXT NULL,
              conflict_json TEXT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              next_attempt_at INTEGER NULL,
              photo_bytes BLOB NULL,
              attachment_name TEXT NULL,
              uploaded_photo_url TEXT NULL,
              PRIMARY KEY (owner_server, owner_user, op_uuid)
            )
          ''');
            raw.execute('''
            INSERT INTO cached_outlets (
              owner_server, owner_user, name, customer_name, synced_at
            ) VALUES (
              'https://example.test', 'sales@example.test',
              'CUST-OLD', 'Outlet Lama', 1735689600
            )
          ''');
            raw.execute('''
            INSERT INTO sync_outbox_entries (
              owner_server, owner_user, op_uuid, op_type, payload_json,
              status, attempts, created_at, updated_at
            ) VALUES (
              'https://example.test', 'sales@example.test', 'uid-1',
              'sales_order', '{"uuid":"uid-1","customer":"CUST-OLD"}',
              'pending', 0, 1735689600, 1735689600
            )
          ''');
            raw.execute('PRAGMA user_version = 5');
          },
        ),
      );
      addTearDown(db.close);

      expect(db.schemaVersion, 6);
      final outlets = await db.getCachedOutlets(owner: testOwner);
      expect(outlets.single.name, 'CUST-OLD');
      final outbox = await db.getOutboxEntries(owner: testOwner);
      expect(outbox.single.opUuid, 'uid-1');

      final removed = await db.removeOutletsNotInCycle(
        'cycle-baru',
        owner: testOwner,
      );
      expect(removed, ['CUST-OLD']);
      expect(await db.getCachedOutlets(owner: testOwner), isEmpty);
      expect((await db.getOutboxEntries(owner: testOwner)).single.opUuid, 'uid-1');

      await db.cacheOutlets(
        const [Outlet(name: 'CUST-1', customerName: 'Outlet Baru')],
        owner: testOwner,
        syncCycleId: 'cycle-baru',
      );
      expect(
        await db.removeOutletsNotInCycle('cycle-baru', owner: testOwner),
        isEmpty,
      );
      expect(
        (await db.getCachedOutlets(owner: testOwner)).single.name,
        'CUST-1',
      );
    },
  );
}
