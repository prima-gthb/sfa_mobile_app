import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sfa_mobile/core/db/app_database.dart';

void main() {
  test('migrasi schema v2 ke v3 menambah disabled tanpa menghapus outbox', () async {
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

    final catalog = await db.getCachedCatalogItems();
    expect(db.schemaVersion, 3);
    expect(catalog.single.itemCode, 'A1');
    expect(catalog.single.itemName, 'Kopi Bubuk');
    expect(catalog.single.disabled, isFalse);
    expect(await db.getKv(catalogFullRefreshPendingKey), '1');

    final outbox = await db.getOutboxEntries();
    expect(outbox.single.opUuid, 'uid-1');
    expect(outbox.single.opType, 'sales_order');
    expect(outbox.single.status, 'pending');
    expect(outbox.single.payloadJson, contains('"item_code":"A1"'));
  });
}
