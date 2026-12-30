import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/outlet.dart';
import '../models/sales_order.dart';
import '../models/stock.dart';
import '../models/visit.dart';

part 'app_database.g.dart';

class CachedOutlets extends Table {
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
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

class CachedVisits extends Table {
  TextColumn get name => text()();
  TextColumn get uuid => text().nullable()();
  TextColumn get customer => text().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get status => text().nullable()();
  DateTimeColumn get checkinTime => dateTime().nullable()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

class KvEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

class CachedCatalogItems extends Table {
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
  Set<Column> get primaryKey => {itemCode};
}

class CachedStockSnapshots extends Table {
  TextColumn get itemCode => text()();
  TextColumn get warehouse => text()();
  RealColumn get actualQty => real()();
  RealColumn get reservedQty => real()();
  RealColumn get availableQty => real()();
  RealColumn get projectedQty => real()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {itemCode, warehouse};
}

class CachedWarehouses extends Table {
  TextColumn get name => text()();
  TextColumn get warehouseName => text()();
  TextColumn get company => text().nullable()();
  BoolColumn get isVehicle => boolean()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {name};
}

class CachedStockOffers extends Table {
  TextColumn get customer => text()();
  TextColumn get itemCode => text()();
  TextColumn get searchText => text()();
  TextColumn get barcodeText => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {customer, itemCode};
}

class CachedOrders extends Table {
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
  Set<Column> get primaryKey => {name};
}

class SyncOutboxEntries extends Table {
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
  Set<Column> get primaryKey => {opUuid};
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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          await m.createAll();
          if (from < 3) {
            final columns = await customSelect(
              'PRAGMA table_info(cached_catalog_items)',
            ).get();
            final hasDisabled = columns.any(
              (row) => row.read<String>('name') == 'disabled',
            );
            if (!hasDisabled) {
              await m.addColumn(cachedCatalogItems, cachedCatalogItems.disabled);
            }
            await into(kvEntries).insertOnConflictUpdate(
              KvEntriesCompanion.insert(
                key: catalogFullRefreshPendingKey,
                value: '1',
                updatedAt: DateTime.now(),
              ),
            );
          }
        },
      );

  Future<void> cacheOutlets(List<Outlet> outlets) async {
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedOutlets,
        outlets
            .where((o) => o.name.isNotEmpty)
            .map(
              (o) => CachedOutletsCompanion.insert(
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
                syncedAt: now,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<Outlet>> getCachedOutlets({String? search}) async {
    final query = select(cachedOutlets);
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

  Future<DateTime?> outletsSyncedAt() async {
    final query = select(cachedOutlets)
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> cacheVisits(List<Visit> visits) async {
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedVisits,
        visits
            .where((v) => v.name.isNotEmpty)
            .map(
              (v) => CachedVisitsCompanion.insert(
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

  Future<List<Visit>> getCachedVisits() async {
    final query = select(cachedVisits)
      ..orderBy([
        (t) => OrderingTerm.desc(t.checkinTime),
        (t) => OrderingTerm.desc(t.syncedAt),
      ]);
    final rows = await query.get();
    final result = <Visit>[];
    for (final row in rows) {
      try {
        result.add(Visit.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>));
      } catch (_) {
        // lewati cache rusak
      }
    }
    return result;
  }

  Future<DateTime?> visitsSyncedAt() async {
    final query = select(cachedVisits)
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> setKv(String key, String value) async {
    await into(kvEntries).insertOnConflictUpdate(
      KvEntriesCompanion.insert(key: key, value: value, updatedAt: DateTime.now()),
    );
  }

  Future<String?> getKv(String key) async {
    final row = await (select(kvEntries)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> cacheCatalogItems(
    List<CatalogItem> items, {
    DateTime? syncedAt,
    bool replace = false,
  }) async {
    final now = syncedAt ?? DateTime.now();
    await transaction(() async {
      if (replace) {
        await delete(cachedCatalogItems).go();
      }
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          cachedCatalogItems,
          items
              .where((item) => item.itemCode.isNotEmpty)
              .map(
                (item) => CachedCatalogItemsCompanion.insert(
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
                  barcodesJson: jsonEncode(item.barcodes.map((e) => e.toJson()).toList()),
                  uomsJson: jsonEncode(item.uoms.map((e) => e.toJson()).toList()),
                  syncedAt: now,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<List<CatalogItem>> getCachedCatalogItems() async {
    final rows = await (select(cachedCatalogItems)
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

  Future<DateTime?> catalogSyncedAt() async {
    final query = select(cachedCatalogItems)
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<void> cacheWarehouses(List<WarehouseInfo> warehouses, {DateTime? syncedAt}) async {
    final now = syncedAt ?? DateTime.now();
    await transaction(() async {
      await delete(cachedWarehouses).go();
      await batch((batch) {
        batch.insertAll(
          cachedWarehouses,
          warehouses
              .where((w) => w.name.isNotEmpty)
              .map(
                (w) => CachedWarehousesCompanion.insert(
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

  Future<List<WarehouseInfo>> getCachedWarehouses() async {
    final rows = await (select(cachedWarehouses)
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
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    await transaction(() async {
      await delete(cachedStockSnapshots).go();
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          cachedStockSnapshots,
          rows
              .where((row) => row.itemCode.isNotEmpty && row.warehouse.isNotEmpty)
              .map(
                (row) => CachedStockSnapshotsCompanion.insert(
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

  Future<List<StockSnapshotRow>> getCachedStockSnapshots({String? itemCode}) async {
    final query = select(cachedStockSnapshots);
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
    DateTime? syncedAt,
  }) async {
    final now = syncedAt ?? DateTime.now();
    final key = customer.trim();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedStockOffers,
        items
            .where((item) => item.itemCode.isNotEmpty)
            .map(
              (item) => CachedStockOffersCompanion.insert(
                customer: key,
                itemCode: item.itemCode,
                searchText:
                    '${item.itemCode} ${item.itemName} ${item.itemGroup ?? ''} ${item.brand ?? ''}'
                        .toLowerCase(),
                barcodeText: item.barcodes.map((b) => b.barcode).join(' ').toLowerCase(),
                payloadJson: jsonEncode(item.toJson()),
                syncedAt: now,
              ),
            )
            .toList(),
      );
    });
  }

  Future<List<CachedStockOfferEntry>> getCachedStockOffers({
    required String customer,
  }) async {
    final key = customer.trim();
    final rows = await (select(cachedStockOffers)
          ..where((t) => t.customer.equals(key))
          ..orderBy([(t) => OrderingTerm.asc(t.itemCode)]))
        .get();
    final result = <CachedStockOfferEntry>[];
    for (final row in rows) {
      try {
        final item = StockItem.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>);
        result.add(CachedStockOfferEntry(item: item, syncedAt: row.syncedAt));
      } catch (_) {
        // lewati payload rusak
      }
    }
    return result;
  }

  Future<void> cacheOrders(List<SalesOrder> orders, {DateTime? syncedAt}) async {
    final now = syncedAt ?? DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        cachedOrders,
        orders
            .where((order) => order.name.isNotEmpty)
            .map(
              (order) => CachedOrdersCompanion.insert(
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

  Future<List<SalesOrder>> getCachedOrders() async {
    final query = select(cachedOrders)
      ..orderBy([
        (t) => OrderingTerm.desc(t.transactionDate),
        (t) => OrderingTerm.desc(t.syncedAt),
      ]);
    final rows = await query.get();
    final result = <SalesOrder>[];
    for (final row in rows) {
      try {
        result.add(SalesOrder.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>));
      } catch (_) {}
    }
    return result;
  }

  Future<SalesOrder?> getCachedOrder(String name) async {
    final row = await (select(cachedOrders)..where((t) => t.name.equals(name)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      return SalesOrder.fromJson(jsonDecode(row.payloadJson) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> ordersSyncedAt() async {
    final query = select(cachedOrders)
      ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.syncedAt;
  }

  Future<bool> enqueueOutbox({
    required String opUuid,
    required String opType,
    required String payloadJson,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final existing = await (select(syncOutboxEntries)
          ..where((t) => t.opUuid.equals(opUuid)))
        .getSingleOrNull();
    if (existing != null) return false;
    final now = DateTime.now();
    await into(syncOutboxEntries).insert(
      SyncOutboxEntriesCompanion.insert(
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

  Future<List<SyncOutboxEntry>> getOutboxEntries({List<String>? statuses}) async {
    final query = select(syncOutboxEntries);
    if (statuses != null && statuses.isNotEmpty) {
      query.where((t) => t.status.isIn(statuses));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.get();
  }

  Future<List<SyncOutboxEntry>> getDueOutboxEntries(DateTime now) async {
    final query = select(syncOutboxEntries)
      ..where(
        (t) =>
            t.status.equals('pending') &
            (t.nextAttemptAt.isNull() | t.nextAttemptAt.isSmallerOrEqualValue(now)),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.get();
  }

  Future<void> updateOutboxEntry(
    String opUuid, {
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? serverName,
    Value<String?>? conflictJson,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? uploadedPhotoUrl,
  }) async {
    await (update(syncOutboxEntries)..where((t) => t.opUuid.equals(opUuid))).write(
      SyncOutboxEntriesCompanion(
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

  Future<void> deleteOutboxEntry(String opUuid) async {
    await (delete(syncOutboxEntries)..where((t) => t.opUuid.equals(opUuid))).go();
  }

  Future<int> outboxCount({List<String>? statuses}) async {
    final query = select(syncOutboxEntries);
    if (statuses != null && statuses.isNotEmpty) {
      query.where((t) => t.status.isIn(statuses));
    }
    final rows = await query.get();
    return rows.length;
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

Future<AppDatabase> openAppDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'sfa_mobile.sqlite'));
  return AppDatabase(
    LazyDatabase(
      () async => NativeDatabase.createInBackground(file),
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
