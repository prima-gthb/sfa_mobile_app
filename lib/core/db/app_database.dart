import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../config/app_config.dart';
import '../models/outlet.dart';
import '../models/sales_order.dart';
import '../models/stock.dart';
import '../models/today_route.dart';
import '../models/visit.dart';
import '../storage/session_store.dart';
import 'owner_scope.dart';

part 'app_database.g.dart';

class CachedOutlets extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get customerName => text()();
  TextColumn get territory => text().nullable()();
  TextColumn get mobileNo => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get visitFrequency => text().nullable()();
  TextColumn get salesPerson => text().nullable()();
  TextColumn get image => text().nullable()();
  TextColumn get defaultPriceList => text().nullable()();
  TextColumn get paymentTerms => text().nullable()();
  TextColumn get syncCycleId => text().nullable()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, name};
}

class CachedVisits extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get uuid => text().nullable()();
  TextColumn get customer => text().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get status => text().nullable()();
  DateTimeColumn get checkinTime => dateTime().nullable()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, name};
}

class KvEntries extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, key};
}

class CachedCatalogItems extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get itemCode => text()();
  TextColumn get itemName => text()();
  TextColumn get itemGroup => text().nullable()();
  TextColumn get stockUom => text().nullable()();
  TextColumn get salesUom => text().nullable()();
  BoolColumn get isStockItem => boolean()();
  BoolColumn get disabled => boolean().withDefault(const Constant(false))();
  BoolColumn get hasBatchNo => boolean()();
  BoolColumn get hasSerialNo => boolean()();
  TextColumn get image => text().nullable()();
  TextColumn get barcodesJson => text()();
  TextColumn get uomsJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, itemCode};
}

class CachedStockSnapshots extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get itemCode => text()();
  TextColumn get warehouse => text()();
  RealColumn get actualQty => real()();
  RealColumn get reservedQty => real()();
  RealColumn get availableQty => real()();
  RealColumn get projectedQty => real()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, itemCode, warehouse};
}

class CachedWarehouses extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get warehouseName => text()();
  TextColumn get company => text().nullable()();
  BoolColumn get isVehicle => boolean()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, name};
}

class CachedStockOffers extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get customer => text()();
  TextColumn get itemCode => text()();
  TextColumn get searchText => text()();
  TextColumn get barcodeText => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, customer, itemCode};
}

class CachedOrders extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get uuid => text().nullable()();
  TextColumn get customer => text().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get workflowState => text().nullable()();
  IntColumn get docstatus => integer()();
  RealColumn get grandTotal => real()();
  DateTimeColumn get transactionDate => dateTime().nullable()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, name};
}

class SyncOutboxEntries extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get opUuid => text()();
  TextColumn get opType => text()();
  TextColumn get payloadJson => text()();
  TextColumn get status => text()();
  IntColumn get attempts => integer()();
  TextColumn get lastError => text().nullable()();
  TextColumn get serverName => text().nullable()();
  TextColumn get conflictJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  BlobColumn get photoBytes => blob().nullable()();
  TextColumn get attachmentName => text().nullable()();
  TextColumn get uploadedPhotoUrl => text().nullable()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, opUuid};
}

class CachedOutletDetails extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get customer => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, customer};
}

class CachedTodayRoutes extends Table {
  TextColumn get ownerServer => text().withDefault(const Constant(''))();
  TextColumn get ownerUser => text().withDefault(const Constant(''))();
  TextColumn get dateKey => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerServer, ownerUser, dateKey};
}

class CachedStockOfferEntry {
  const CachedStockOfferEntry({required this.item, required this.syncedAt});
  final StockItem item;
  final DateTime syncedAt;
}

@DriftDatabase(
  tables: [
    CachedOutlets,
    CachedVisits,
    KvEntries,
    CachedCatalogItems,
    CachedStockSnapshots,
    CachedWarehouses,
    CachedStockOffers,
    CachedOrders,
    SyncOutboxEntries,
    CachedOutletDetails,
    CachedTodayRoutes,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      await m.createAll();
      if (from < 3) {
        if (!await _hasColumn('cached_catalog_items', 'disabled')) {
          await m.addColumn(cachedCatalogItems, cachedCatalogItems.disabled);
        }
      }
      if (from < 4) {
        await _upgradeToOwnerScope(m);
      }
      if (from < 6) {
        if (!await _hasColumn('cached_outlets', 'sync_cycle_id')) {
          await m.addColumn(cachedOutlets, cachedOutlets.syncCycleId);
        }
      }
      if (from < 3) {
        await into(kvEntries).insertOnConflictUpdate(
          KvEntriesCompanion.insert(
            ownerServer: const Value(''),
            ownerUser: const Value(''),
            key: catalogFullRefreshPendingKey,
            value: '1',
            updatedAt: DateTime.now(),
          ),
        );
      }
    },
  );

  Future<bool> _hasColumn(String table, String column) async {
    final columns = await customSelect('PRAGMA table_info($table)').get();
    return columns.any((row) => row.read<String>('name') == column);
  }

  Future<void> _upgradeToOwnerScope(Migrator m) async {
    if (!await _hasColumn('cached_outlets', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedOutlets,
          newColumns: [cachedOutlets.ownerServer, cachedOutlets.ownerUser],
        ),
      );
    }
    if (!await _hasColumn('cached_visits', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedVisits,
          newColumns: [cachedVisits.ownerServer, cachedVisits.ownerUser],
        ),
      );
    }
    if (!await _hasColumn('kv_entries', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          kvEntries,
          newColumns: [kvEntries.ownerServer, kvEntries.ownerUser],
        ),
      );
    }
    if (!await _hasColumn('cached_catalog_items', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedCatalogItems,
          newColumns: [
            cachedCatalogItems.ownerServer,
            cachedCatalogItems.ownerUser,
          ],
        ),
      );
    }
    if (!await _hasColumn('cached_stock_snapshots', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedStockSnapshots,
          newColumns: [
            cachedStockSnapshots.ownerServer,
            cachedStockSnapshots.ownerUser,
          ],
        ),
      );
    }
    if (!await _hasColumn('cached_warehouses', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedWarehouses,
          newColumns: [
            cachedWarehouses.ownerServer,
            cachedWarehouses.ownerUser,
          ],
        ),
      );
    }
    if (!await _hasColumn('cached_stock_offers', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedStockOffers,
          newColumns: [
            cachedStockOffers.ownerServer,
            cachedStockOffers.ownerUser,
          ],
        ),
      );
    }
    if (!await _hasColumn('cached_orders', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          cachedOrders,
          newColumns: [cachedOrders.ownerServer, cachedOrders.ownerUser],
        ),
      );
    }
    if (!await _hasColumn('sync_outbox_entries', 'owner_server')) {
      await m.alterTable(
        TableMigration(
          syncOutboxEntries,
          newColumns: [
            syncOutboxEntries.ownerServer,
            syncOutboxEntries.ownerUser,
          ],
        ),
      );
    }
  }

  Future<void> claimLegacyOwner(OwnerScope owner) async {
    if (!owner.isValid) return;
    await transaction(() async {
      await _claimTable('cached_outlets', const ['name'], owner);
      await _claimTable('cached_visits', const ['name'], owner);
      await _claimTable('kv_entries', const ['key'], owner);
      await _claimTable('cached_catalog_items', const ['item_code'], owner);
      await _claimTable('cached_stock_snapshots', const [
        'item_code',
        'warehouse',
      ], owner);
      await _claimTable('cached_warehouses', const ['name'], owner);
      await _claimTable('cached_stock_offers', const [
        'customer',
        'item_code',
      ], owner);
      await _claimTable('cached_orders', const ['name'], owner);
      await _claimTable('sync_outbox_entries', const ['op_uuid'], owner);
    });
  }

  Future<void> _claimTable(
    String table,
    List<String> pkColumns,
    OwnerScope owner,
  ) async {
    final pkMatch = pkColumns.map((c) => 't."$c" = $table."$c"').join(' AND ');
    await customStatement(
      'DELETE FROM $table WHERE (owner_server = \'\' OR owner_user = \'\') '
      'AND EXISTS (SELECT 1 FROM $table AS t WHERE t.owner_server = ? AND t.owner_user = ? '
      'AND $pkMatch)',
      [owner.server, owner.user],
    );
    await customStatement(
      'UPDATE $table SET owner_server = ?, owner_user = ? '
      'WHERE owner_server = \'\' OR owner_user = \'\'',
      [owner.server, owner.user],
    );
  }

  Future<void> clearOwnerData(OwnerScope owner) async {
    if (!owner.isValid) return;
    await transaction(() async {
      await (delete(cachedOutlets)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedVisits)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(kvEntries)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedCatalogItems)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedStockSnapshots)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedWarehouses)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedStockOffers)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedOrders)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(syncOutboxEntries)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedOutletDetails)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await (delete(cachedTodayRoutes)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
    });
  }

  Future<void> cacheOutlets(
    List<Outlet> outlets, {
    required OwnerScope owner,
    String? syncCycleId,
  }) async {
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedOutlets,
        outlets
            .where((o) => o.name.isNotEmpty)
            .map(
              (o) => CachedOutletsCompanion.insert(
                ownerServer: Value(owner.server),
                ownerUser: Value(owner.user),
                name: o.name,
                customerName: o.customerName,
                territory: Value(o.territory),
                mobileNo: Value(o.mobileNo),
                latitude: Value(o.latitude),
                longitude: Value(o.longitude),
                visitFrequency: Value(o.visitFrequency),
                salesPerson: Value(o.salesPerson),
                image: Value(o.image),
                defaultPriceList: Value(o.defaultPriceList),
                paymentTerms: Value(o.paymentTerms),
                syncCycleId: Value(syncCycleId),
                syncedAt: now,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Outlet>> getCachedOutlets({
    required OwnerScope owner,
    String? search,
  }) async {
    final query = select(cachedOutlets)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      );
    final term = search?.trim().toLowerCase();
    if (term != null && term.isNotEmpty) {
      query.where(
        (t) =>
            t.customerName.lower().like('%$term%') |
            t.name.lower().like('%$term%') |
            t.mobileNo.lower().like('%$term%'),
      );
    }
    query.orderBy([(t) => OrderingTerm.asc(t.customerName)]);
    final rows = await query.get();
    return rows.map(_outletFromRow).toList();
  }

  Future<DateTime?> outletsSyncedAt({required OwnerScope owner}) async {
    final query = select(cachedOutlets)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> cacheVisits(
    List<Visit> visits, {
    required OwnerScope owner,
  }) async {
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedVisits,
        visits
            .where((v) => v.name.isNotEmpty)
            .map(
              (v) => CachedVisitsCompanion.insert(
                ownerServer: Value(owner.server),
                ownerUser: Value(owner.user),
                name: v.name,
                uuid: Value(v.uuid),
                customer: Value(v.customer),
                customerName: Value(v.customerName),
                status: Value(v.status),
                checkinTime: Value(v.checkinTime),
                payloadJson: jsonEncode(v.toJson()),
                syncedAt: now,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Visit>> getCachedVisits({required OwnerScope owner}) async {
    final query = select(cachedVisits)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.checkinTime),
        (t) => OrderingTerm.desc(t.syncedAt),
      ]);
    final rows = await query.get();
    final result = <Visit>[];
    for (final row in rows) {
      try {
        result.add(
          Visit.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>),
        );
      } catch (_) {
        // lewati cache rusak
      }
    }
    return result;
  }

  Future<DateTime?> visitsSyncedAt({required OwnerScope owner}) async {
    final query = select(cachedVisits)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> setKv(
    String key,
    String value, {
    required OwnerScope owner,
  }) async {
    await into(kvEntries).insertOnConflictUpdate(
      KvEntriesCompanion.insert(
        ownerServer: Value(owner.server),
        ownerUser: Value(owner.user),
        key: key,
        value: value,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<String?> getKv(String key, {required OwnerScope owner}) async {
    final row =
        await (select(kvEntries)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user) &
                  t.key.equals(key),
            ))
            .getSingleOrNull();
    return row?.value;
  }

  Future<void> cacheCatalogItems(
    List<CatalogItem> items, {
    required OwnerScope owner,
    DateTime? syncedAt,
    bool replace = false,
  }) async {
    final now = syncedAt ?? DateTime.now();
    final disabledCodes = items
        .where((item) => item.disabled && item.itemCode.isNotEmpty)
        .map((item) => item.itemCode)
        .toList();
    await transaction(() async {
      if (replace) {
        await (delete(cachedCatalogItems)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user),
            ))
            .go();
      }
      if (disabledCodes.isNotEmpty) {
        await _deleteInactiveItems(disabledCodes, owner);
      }
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          cachedCatalogItems,
          items
              .where((item) => item.itemCode.isNotEmpty && !item.disabled)
              .map(
                (item) => CachedCatalogItemsCompanion.insert(
                  ownerServer: Value(owner.server),
                  ownerUser: Value(owner.user),
                  itemCode: item.itemCode,
                  itemName: item.itemName,
                  itemGroup: Value(item.itemGroup),
                  stockUom: Value(item.stockUom),
                  salesUom: Value(item.salesUom),
                  isStockItem: item.isStockItem,
                  disabled: Value(item.disabled),
                  hasBatchNo: item.hasBatchNo,
                  hasSerialNo: item.hasSerialNo,
                  image: Value(item.image),
                  barcodesJson: jsonEncode(
                    item.barcodes.map((e) => e.toJson()).toList(),
                  ),
                  uomsJson: jsonEncode(
                    item.uoms.map((e) => e.toJson()).toList(),
                  ),
                  syncedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<void> removeInactiveItems(
    Iterable<String> itemCodes, {
    required OwnerScope owner,
  }) async {
    final codes = itemCodes
        .map((code) => code.trim())
        .where((code) => code.isNotEmpty)
        .toSet()
        .toList();
    if (codes.isEmpty) return;
    await transaction(() => _deleteInactiveItems(codes, owner));
  }

  Future<void> _deleteInactiveItems(
    List<String> codes,
    OwnerScope owner,
  ) async {
    await (delete(cachedCatalogItems)..where(
          (t) =>
              t.ownerServer.equals(owner.server) &
              t.ownerUser.equals(owner.user) &
              t.itemCode.isIn(codes),
        ))
        .go();
    await (delete(cachedStockOffers)..where(
          (t) =>
              t.ownerServer.equals(owner.server) &
              t.ownerUser.equals(owner.user) &
              t.itemCode.isIn(codes),
        ))
        .go();
  }

  Future<List<String>> removeOutletsNotInCycle(
    String syncCycleId, {
    required OwnerScope owner,
  }) async {
    final cycle = syncCycleId.trim();
    if (cycle.isEmpty) return const [];
    final staleRows =
        await (select(cachedOutlets)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user) &
                  (t.syncCycleId.isNull() |
                      t.syncCycleId.equals(cycle).not()),
            ))
            .get();
    final names = staleRows
        .map((row) => row.name)
        .where((name) => name.isNotEmpty)
        .toList();
    if (names.isEmpty) return const [];
    await transaction(() async {
      await (delete(cachedOutlets)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.name.isIn(names),
          ))
          .go();
      await (delete(cachedOutletDetails)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.customer.isIn(names),
          ))
          .go();
    });
    return names;
  }

  Future<void> removeInactiveOutlets(
    Iterable<String> customers, {
    required OwnerScope owner,
  }) async {
    final names = customers
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
    if (names.isEmpty) return;
    await transaction(() async {
      await (delete(cachedOutlets)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.name.isIn(names),
          ))
          .go();
      await (delete(cachedOutletDetails)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.customer.isIn(names),
          ))
          .go();
    });
  }

  Future<List<CatalogItem>> getCachedCatalogItems({
    required OwnerScope owner,
  }) async {
    final rows =
        await (select(cachedCatalogItems)
              ..where(
                (t) =>
                    t.ownerServer.equals(owner.server) &
                    t.ownerUser.equals(owner.user),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.itemName)]))
            .get();
    return rows.map((row) {
      List<dynamic> barcodes = const [];
      List<dynamic> uoms = const [];
      try {
        barcodes = jsonDecode(row.barcodesJson) as List<dynamic>;
      } catch (_) {}
      try {
        uoms = jsonDecode(row.uomsJson) as List<dynamic>;
      } catch (_) {}
      return CatalogItem(
        itemCode: row.itemCode,
        itemName: row.itemName,
        itemGroup: row.itemGroup,
        stockUom: row.stockUom,
        salesUom: row.salesUom,
        isStockItem: row.isStockItem,
        disabled: row.disabled,
        hasBatchNo: row.hasBatchNo,
        hasSerialNo: row.hasSerialNo,
        image: row.image,
        barcodes: barcodes
            .whereType<Map>()
            .map((e) => ItemBarcodeInfo.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        uoms: uoms
            .whereType<Map>()
            .map((e) => ItemUomInfo.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    }).toList();
  }

  Future<DateTime?> catalogSyncedAt({required OwnerScope owner}) async {
    final query = select(cachedCatalogItems)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> cacheWarehouses(
    List<WarehouseInfo> warehouses, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    await transaction(() async {
      await (delete(cachedWarehouses)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await batch((batch) {
        batch.insertAll(
          cachedWarehouses,
          warehouses
              .where((w) => w.name.isNotEmpty)
              .map(
                (w) => CachedWarehousesCompanion.insert(
                  ownerServer: Value(owner.server),
                  ownerUser: Value(owner.user),
                  name: w.name,
                  warehouseName: w.warehouseName,
                  company: Value(w.company),
                  isVehicle: w.isVehicle,
                  syncedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<List<WarehouseInfo>> getCachedWarehouses({
    required OwnerScope owner,
  }) async {
    final rows =
        await (select(cachedWarehouses)
              ..where(
                (t) =>
                    t.ownerServer.equals(owner.server) &
                    t.ownerUser.equals(owner.user),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return rows
        .map(
          (row) => WarehouseInfo(
            name: row.name,
            warehouseName: row.warehouseName,
            company: row.company,
            isVehicle: row.isVehicle,
          ),
        )
        .toList();
  }

  Future<void> cacheStockSnapshots(
    List<StockSnapshotRow> rows, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    await transaction(() async {
      await (delete(cachedStockSnapshots)..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user),
          ))
          .go();
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          cachedStockSnapshots,
          rows
              .where(
                (row) => row.itemCode.isNotEmpty && row.warehouse.isNotEmpty,
              )
              .map(
                (row) => CachedStockSnapshotsCompanion.insert(
                  ownerServer: Value(owner.server),
                  ownerUser: Value(owner.user),
                  itemCode: row.itemCode,
                  warehouse: row.warehouse,
                  actualQty: row.actualQty,
                  reservedQty: row.reservedQty,
                  availableQty: row.availableQty,
                  projectedQty: row.projectedQty,
                  syncedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<List<StockSnapshotRow>> getCachedStockSnapshots({
    required OwnerScope owner,
    String? itemCode,
  }) async {
    final query = select(cachedStockSnapshots)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      );
    if (itemCode != null && itemCode.isNotEmpty) {
      query.where((t) => t.itemCode.equals(itemCode));
    }
    final rows = await query.get();
    return rows
        .map(
          (row) => StockSnapshotRow(
            itemCode: row.itemCode,
            warehouse: row.warehouse,
            actualQty: row.actualQty,
            reservedQty: row.reservedQty,
            availableQty: row.availableQty,
            projectedQty: row.projectedQty,
          ),
        )
        .toList();
  }

  Future<void> cacheStockOffers(
    String customer,
    List<StockItem> items, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    final key = customer.trim();
    final disabledCodes = items
        .where((item) => item.disabled && item.itemCode.isNotEmpty)
        .map((item) => item.itemCode)
        .toSet()
        .toList();
    await transaction(() async {
      if (disabledCodes.isNotEmpty) {
        await (delete(cachedStockOffers)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user) &
                  t.customer.equals(key) &
                  t.itemCode.isIn(disabledCodes),
            ))
            .go();
      }
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          cachedStockOffers,
          items
              .where((item) => item.itemCode.isNotEmpty && !item.disabled)
              .map(
              (item) => CachedStockOffersCompanion.insert(
                ownerServer: Value(owner.server),
                ownerUser: Value(owner.user),
                customer: key,
                itemCode: item.itemCode,
                searchText:
                    '${item.itemCode} ${item.itemName} ${item.itemGroup ?? ''} ${item.brand ?? ''}'
                        .toLowerCase(),
                barcodeText: item.barcodes
                    .map((b) => b.barcode)
                    .join(' ')
                    .toLowerCase(),
                payloadJson: jsonEncode(item.toJson()),
                syncedAt: now,
              ),
            )
            .toList(),
      );
      });
    });
  }

  Future<List<CachedStockOfferEntry>> getCachedStockOffers({
    required OwnerScope owner,
    required String customer,
  }) async {
    final key = customer.trim();
    final rows =
        await (select(cachedStockOffers)
              ..where(
                (t) =>
                    t.ownerServer.equals(owner.server) &
                    t.ownerUser.equals(owner.user) &
                    t.customer.equals(key),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.itemCode)]))
            .get();
    final result = <CachedStockOfferEntry>[];
    for (final row in rows) {
      try {
        final item = StockItem.fromJson(
          jsonDecode(row.payloadJson) as Map<String, dynamic>,
        );
        result.add(CachedStockOfferEntry(item: item, syncedAt: row.syncedAt));
      } catch (_) {
        // lewati payload rusak
      }
    }
    return result;
  }

  Future<void> cacheOrders(
    List<SalesOrder> orders, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedOrders,
        orders
            .where((order) => order.name.isNotEmpty)
            .map(
              (order) => CachedOrdersCompanion.insert(
                ownerServer: Value(owner.server),
                ownerUser: Value(owner.user),
                name: order.name,
                uuid: Value(order.customSfaUuid),
                customer: Value(order.customer),
                customerName: Value(order.customerName),
                status: Value(order.status),
                workflowState: Value(order.workflowState),
                docstatus: order.docstatus,
                grandTotal: order.grandTotal,
                transactionDate: Value(order.transactionDate),
                payloadJson: jsonEncode(order.toJson()),
                syncedAt: now,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<SalesOrder>> getCachedOrders({required OwnerScope owner}) async {
    final query = select(cachedOrders)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.transactionDate),
        (t) => OrderingTerm.desc(t.syncedAt),
      ]);
    final rows = await query.get();
    final result = <SalesOrder>[];
    for (final row in rows) {
      try {
        result.add(
          SalesOrder.fromJson(
            jsonDecode(row.payloadJson) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    return result;
  }

  Future<SalesOrder?> getCachedOrder(
    String name, {
    required OwnerScope owner,
  }) async {
    final row =
        await (select(cachedOrders)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user) &
                  t.name.equals(name),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    try {
      return SalesOrder.fromJson(
        jsonDecode(row.payloadJson) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> ordersSyncedAt({required OwnerScope owner}) async {
    final query = select(cachedOrders)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<bool> enqueueOutbox({
    required OwnerScope owner,
    required String opUuid,
    required String opType,
    required String payloadJson,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final existing =
        await (select(syncOutboxEntries)..where(
              (t) =>
                  t.ownerServer.equals(owner.server) &
                  t.ownerUser.equals(owner.user) &
                  t.opUuid.equals(opUuid),
            ))
            .getSingleOrNull();
    if (existing != null) return false;
    final latest =
        await (select(syncOutboxEntries)
              ..where(
                (t) =>
                    t.ownerServer.equals(owner.server) &
                    t.ownerUser.equals(owner.user),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(1))
            .getSingleOrNull();
    var now = DateTime.now();
    if (latest != null && !now.isAfter(latest.createdAt)) {
      now = latest.createdAt.add(const Duration(microseconds: 1));
    }
    await into(syncOutboxEntries).insert(
      SyncOutboxEntriesCompanion.insert(
        ownerServer: Value(owner.server),
        ownerUser: Value(owner.user),
        opUuid: opUuid,
        opType: opType,
        payloadJson: payloadJson,
        status: 'pending',
        attempts: 0,
        lastError: const Value(null),
        serverName: const Value(null),
        conflictJson: const Value(null),
        createdAt: now,
        updatedAt: now,
        nextAttemptAt: const Value(null),
        photoBytes: Value(photoBytes),
        attachmentName: Value(attachmentName),
        uploadedPhotoUrl: const Value(null),
      ),
    );
    return true;
  }

  Future<List<SyncOutboxEntry>> getOutboxEntries({
    required OwnerScope owner,
    List<String>? statuses,
  }) async {
    final query = select(syncOutboxEntries)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      );
    if (statuses != null && statuses.isNotEmpty) {
      query.where((t) => t.status.isIn(statuses));
    }
    query.orderBy([
      (t) => OrderingTerm.asc(t.createdAt),
      (t) => OrderingTerm.asc(CustomExpression<int>('rowid')),
    ]);
    return query.get();
  }

  Future<List<SyncOutboxEntry>> getDueOutboxEntries(
    DateTime now, {
    required OwnerScope owner,
  }) async {
    final query = select(syncOutboxEntries)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) &
            t.ownerUser.equals(owner.user) &
            t.status.equals('pending') &
            (t.nextAttemptAt.isNull() |
                t.nextAttemptAt.isSmallerOrEqualValue(now)),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(CustomExpression<int>('rowid')),
      ]);
    return query.get();
  }

  Future<void> updateOutboxEntry(
    String opUuid, {
    required OwnerScope owner,
    Value<String>? status,
    Value<String>? payloadJson,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? serverName,
    Value<String?>? conflictJson,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? uploadedPhotoUrl,
  }) async {
    await (update(syncOutboxEntries)..where(
          (t) =>
              t.ownerServer.equals(owner.server) &
              t.ownerUser.equals(owner.user) &
              t.opUuid.equals(opUuid),
        ))
        .write(
          SyncOutboxEntriesCompanion(
            payloadJson: payloadJson ?? const Value.absent(),
            status: status ?? const Value.absent(),
            attempts: attempts ?? const Value.absent(),
            lastError: lastError ?? const Value.absent(),
            serverName: serverName ?? const Value.absent(),
            conflictJson: conflictJson ?? const Value.absent(),
            nextAttemptAt: nextAttemptAt ?? const Value.absent(),
            uploadedPhotoUrl: uploadedPhotoUrl ?? const Value.absent(),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> deleteOutboxEntry(
    String opUuid, {
    required OwnerScope owner,
  }) async {
    await (delete(syncOutboxEntries)..where(
          (t) =>
              t.ownerServer.equals(owner.server) &
              t.ownerUser.equals(owner.user) &
              t.opUuid.equals(opUuid),
        ))
        .go();
  }

  Future<int> outboxCount({
    required OwnerScope owner,
    List<String>? statuses,
  }) async {
    final query = select(syncOutboxEntries)
      ..where(
        (t) =>
            t.ownerServer.equals(owner.server) & t.ownerUser.equals(owner.user),
      );
    if (statuses != null && statuses.isNotEmpty) {
      query.where((t) => t.status.isIn(statuses));
    }
    final rows = await query.get();
    return rows.length;
  }

  Future<int> activeOutboxCount(OwnerScope owner) =>
      outboxCount(owner: owner, statuses: activeOutboxStatuses);

  Future<void> cacheOutletDetail(
    OutletDetail detail, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final name = detail.outlet.name;
    if (name.isEmpty) return;
    final now = syncedAt ?? DateTime.now();
    await into(cachedOutletDetails).insertOnConflictUpdate(
      CachedOutletDetailsCompanion.insert(
        ownerServer: Value(owner.server),
        ownerUser: Value(owner.user),
        customer: name,
        payloadJson: jsonEncode(detail.toJson()),
        syncedAt: now,
      ),
    );
  }

  Future<OutletDetail?> getCachedOutletDetail(
    String customer, {
    required OwnerScope owner,
  }) async {
    final row = await (select(cachedOutletDetails)
          ..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.customer.equals(customer),
          ))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      return OutletDetail.fromJson(
        jsonDecode(row.payloadJson) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheTodayRoute(
    TodayRoute route, {
    required OwnerScope owner,
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    final key = _dateKey(route.date ?? now);
    await into(cachedTodayRoutes).insertOnConflictUpdate(
      CachedTodayRoutesCompanion.insert(
        ownerServer: Value(owner.server),
        ownerUser: Value(owner.user),
        dateKey: key,
        payloadJson: jsonEncode(route.toJson()),
        syncedAt: now,
      ),
    );
  }

  Future<TodayRoute?> getCachedTodayRoute({
    required OwnerScope owner,
    required DateTime date,
  }) async {
    final key = _dateKey(date);
    final row = await (select(cachedTodayRoutes)
          ..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.dateKey.equals(key),
          ))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      return TodayRoute.fromJson(
        jsonDecode(row.payloadJson) as Map<String, dynamic>,
        fetchedAt: row.syncedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Visit?> getCachedVisit(String name, {required OwnerScope owner}) async {
    final row = await (select(cachedVisits)
          ..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.name.equals(name),
          ))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      return Visit.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> removeCachedVisit(String name, {required OwnerScope owner}) async {
    await (delete(cachedVisits)
          ..where(
            (t) =>
                t.ownerServer.equals(owner.server) &
                t.ownerUser.equals(owner.user) &
                t.name.equals(name),
          ))
        .go();
  }

  String _dateKey(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  Outlet _outletFromRow(CachedOutlet row) => Outlet(
    name: row.name,
    customerName: row.customerName,
    territory: row.territory,
    mobileNo: row.mobileNo,
    latitude: row.latitude,
    longitude: row.longitude,
    visitFrequency: row.visitFrequency,
    salesPerson: row.salesPerson,
    image: row.image,
    defaultPriceList: row.defaultPriceList,
    paymentTerms: row.paymentTerms,
  );
}

const _sqlitePlainHeader = 'SQLite format 3\u0000';

Future<String> _getOrCreateDbKey(SessionStore store) async {
  final existing = await store.read(AppConfig.keyDbEncryptionKey);
  if (existing != null && RegExp(r'^[0-9a-f]{64}$').hasMatch(existing)) {
    return existing;
  }
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  final key = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  await store.write(AppConfig.keyDbEncryptionKey, key);
  return key;
}

Future<bool> isPlaintextSqliteFile(File file) async {
  if (!await file.exists()) return false;
  final handle = await file.open();
  try {
    final header = await handle.read(16);
    return header.length >= 16 &&
        String.fromCharCodes(header) == _sqlitePlainHeader;
  } finally {
    await handle.close();
  }
}

String _sqlcipherKeyClause(String keyHex) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(keyHex)) {
    throw ArgumentError('Kunci database tidak valid.');
  }
  return 'x\'$keyHex\'';
}

Future<void> migratePlainDatabaseToEncrypted({
  required File source,
  required File target,
  required String keyHex,
}) async {
  if (await target.exists()) {
    await target.delete();
  }
  final sourceDb = sqlite.sqlite3.open(source.path);
  try {
    sourceDb.execute(
      'ATTACH DATABASE ? AS encrypted KEY "${_sqlcipherKeyClause(keyHex)}"',
      [target.path],
    );
    sourceDb.select("SELECT sqlcipher_export('encrypted')");
    sourceDb.execute('DETACH DATABASE encrypted');
  } finally {
    sourceDb.close();
  }
  final verify = sqlite.sqlite3.open(target.path);
  try {
    verify.execute('PRAGMA key = "${_sqlcipherKeyClause(keyHex)}"');
    verify.select('SELECT count(*) FROM sqlite_master');
  } finally {
    verify.close();
  }
}

Future<void> migrateLegacyDatabaseIfNeeded(File dbFile, String keyHex) async {
  if (!await isPlaintextSqliteFile(dbFile)) return;
  final temp = File('${dbFile.path}.enc.tmp');
  final backup = File('${dbFile.path}.legacy');
  if (await temp.exists()) await temp.delete();
  if (await backup.exists()) await backup.delete();
  await migratePlainDatabaseToEncrypted(
    source: dbFile,
    target: temp,
    keyHex: keyHex,
  );
  await dbFile.rename(backup.path);
  try {
    await temp.rename(dbFile.path);
    final verify = sqlite.sqlite3.open(dbFile.path);
    try {
      verify.execute('PRAGMA key = "${_sqlcipherKeyClause(keyHex)}"');
      verify.select('SELECT count(*) FROM sqlite_master');
    } finally {
      verify.close();
    }
    await backup.delete();
  } catch (_) {
    if (await dbFile.exists()) await dbFile.delete();
    if (await backup.exists()) await backup.rename(dbFile.path);
    rethrow;
  }
}

Future<AppDatabase> openAppDatabase(
  SessionStore store, {
  Directory? directory,
}) async {
  final dir = directory ?? await getApplicationDocumentsDirectory();
  final keyHex = await _getOrCreateDbKey(store);
  final file = File(p.join(dir.path, 'sfa_mobile.sqlite'));
  await migrateLegacyDatabaseIfNeeded(file, keyHex);
  return AppDatabase(
    LazyDatabase(
      () async => NativeDatabase.createInBackground(
        file,
        setup: (db) {
          db.execute('PRAGMA key = "${_sqlcipherKeyClause(keyHex)}"');
        },
      ),
    ),
  );
}

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('Override appDatabaseProvider'),
);

/// Helper untuk decode JSON dengan aman (dipakai test & cache).
Map<String, dynamic> decodeJsonMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

const catalogFullRefreshPendingKey = 'catalog_full_refresh_pending';

const activeOutboxStatuses = ['pending', 'failed', 'conflict', 'review'];
