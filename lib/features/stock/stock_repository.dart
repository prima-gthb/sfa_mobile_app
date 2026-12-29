import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

class StockRepository {
  StockRepository(this._api, this._db);

  final SfaApi _api;
  final AppDatabase _db;

  Future<StockSearchResult> search({
    String? query,
    String? barcode,
    String? customer,
    double qty = 1,
    String? uom,
    String? warehouse,
  }) async {
    final term = query?.trim();
    final code = barcode?.trim();
    try {
      final result = await _api.searchStock(
        search: (term == null || term.isEmpty) ? null : term,
        barcode: (code == null || code.isEmpty) ? null : code,
        customer: customer,
        warehouse: warehouse,
        qty: qty,
        uom: uom,
      );
      await _db.cacheStockOffers(
        customer ?? '',
        result.items,
        syncedAt: result.syncedAt ?? DateTime.now(),
      );
      return result;
    } on ApiException {
      final offline = await _offlineSearch(
        query: term,
        barcode: code,
        customer: customer,
      );
      if (offline != null) return offline;
      rethrow;
    }
  }

  Future<StockItem> itemDetail(
    String itemCode, {
    String? customer,
    double qty = 1,
    String? uom,
    String? warehouse,
  }) async {
    try {
      final item = await _api.stockItemDetail(
        itemCode,
        customer: customer,
        qty: qty,
        uom: uom,
        warehouse: warehouse,
      );
      await _db.cacheStockOffers(customer ?? '', [item]);
      return item;
    } on ApiException {
      final offers = await _db.getCachedStockOffers(customer: customer ?? '');
      for (final entry in offers.reversed) {
        if (entry.item.itemCode == itemCode) return entry.item;
      }
      final catalog = await _db.getCachedCatalogItems();
      final match = catalog.where((e) => e.itemCode == itemCode).toList();
      if (match.isNotEmpty) {
        final stockMap = await _buildStockMap([itemCode]);
        return match.first.toStockItem(
          customer: customer,
          stock: stockMap[itemCode],
          warehouses: await _db.getCachedWarehouses(),
        );
      }
      rethrow;
    }
  }

  Future<StockSearchResult?> _offlineSearch({
    String? query,
    String? barcode,
    String? customer,
  }) async {
    final hasQuery = (query != null && query.isNotEmpty);
    final hasBarcode = (barcode != null && barcode.isNotEmpty);
    final warehouses = await _db.getCachedWarehouses();
    final offers = await _db.getCachedStockOffers(customer: customer ?? '');
    final matchedOffers = offers.where((entry) {
      if (hasBarcode) return entry.item.matchesBarcode(barcode);
      if (hasQuery) return entry.item.matches(query);
      return true;
    }).toList();
    if (matchedOffers.isNotEmpty) {
      DateTime? syncedAt;
      for (final entry in matchedOffers) {
        if (syncedAt == null || entry.syncedAt.isAfter(syncedAt)) {
          syncedAt = entry.syncedAt;
        }
      }
      return StockSearchResult(
        items: matchedOffers.map((e) => e.item).toList(),
        customer: customer,
        warehouses: warehouses,
        syncedAt: syncedAt,
        fromCache: true,
      );
    }
    final catalog = await _db.getCachedCatalogItems();
    if (catalog.isEmpty) return null;
    final matchedCatalog = catalog.where((item) {
      if (hasBarcode) {
        return item.barcodeText.split(' ').any((code) => code == barcode.toLowerCase()) ||
            item.itemCode.toLowerCase() == barcode.toLowerCase();
      }
      if (hasQuery) return item.matches(query);
      return true;
    }).take(50).toList();
    if (matchedCatalog.isEmpty) return null;
    final stockMap = await _buildStockMap(
      matchedCatalog.map((e) => e.itemCode).toList(),
    );
    final items = matchedCatalog
        .map(
          (item) => item.toStockItem(
            customer: customer,
            stock: stockMap[item.itemCode],
            warehouses: warehouses,
          ),
        )
        .toList();
    return StockSearchResult(
      items: items,
      customer: customer,
      warehouses: warehouses,
      syncedAt: await _db.catalogSyncedAt(),
      fromCache: true,
    );
  }

  Future<Map<String, StockInfo>> _buildStockMap(List<String> itemCodes) async {
    final warehouses = await _db.getCachedWarehouses();
    final snapshots = await _db.getCachedStockSnapshots();
    final result = <String, StockInfo>{};
    for (final itemCode in itemCodes) {
      final rows = <StockWarehouseRow>[];
      var totalActual = 0.0;
      var totalReserved = 0.0;
      var totalAvailable = 0.0;
      var totalProjected = 0.0;
      for (final warehouse in warehouses) {
        final snapshot = snapshots
            .where((r) => r.itemCode == itemCode && r.warehouse == warehouse.name)
            .toList();
        final actual = snapshot.isEmpty ? 0.0 : snapshot.first.actualQty;
        final reserved = snapshot.isEmpty ? 0.0 : snapshot.first.reservedQty;
        final available = snapshot.isEmpty ? 0.0 : snapshot.first.availableQty;
        final projected = snapshot.isEmpty ? 0.0 : snapshot.first.projectedQty;
        totalActual += actual;
        totalReserved += reserved;
        totalAvailable += available;
        totalProjected += projected;
        rows.add(
          StockWarehouseRow(
            warehouse: warehouse.name,
            warehouseName: warehouse.warehouseName,
            company: warehouse.company,
            actualQty: actual,
            reservedQty: reserved,
            availableQty: available,
            projectedQty: projected,
            availableInUom: available,
            isVehicle: warehouse.isVehicle,
          ),
        );
      }
      result[itemCode] = StockInfo(
        actualQty: totalActual,
        reservedQty: totalReserved,
        availableQty: totalAvailable,
        projectedQty: totalProjected,
        byWarehouse: rows,
        conversionFactor: 1,
        availableInUom: totalAvailable,
      );
    }
    return result;
  }
}

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
  ),
);
