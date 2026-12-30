import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

class StockRepository {
  StockRepository(this._api, this._db, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;

  OwnerScope _requireOwner() {
    final owner = _owner;
    if (owner == null || !owner.isValid) {
      throw StateError('Pemilik data lokal belum tersedia.');
    }
    return owner;
  }

  Future<StockSearchResult> search({
    String? query,
    String? barcode,
    String? customer,
    double qty = 1,
    String? uom,
    String? warehouse,
    bool activeOnly = true,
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
        activeOnly: activeOnly,
      );
      final owner = _owner;
      if (owner != null) {
        await _db.cacheStockOffers(
          customer ?? '',
          result.items,
          owner: owner,
          syncedAt: result.syncedAt ?? DateTime.now(),
        );
      }
      return result;
    } on ApiException {
      final offline = await _offlineSearch(
        query: term,
        barcode: code,
        customer: customer,
        activeOnly: activeOnly,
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
    bool activeOnly = true,
  }) async {
    try {
      final item = await _api.stockItemDetail(
        itemCode,
        customer: customer,
        qty: qty,
        uom: uom,
        warehouse: warehouse,
        activeOnly: activeOnly,
      );
      final owner = _owner;
      if (owner != null) {
        await _db.cacheStockOffers(customer ?? '', [item], owner: owner);
      }
      return item;
    } on ApiException {
      final owner = _requireOwner();
      final catalog = await _db.getCachedCatalogItems(owner: owner);
      final disabledMap = {
        for (final item in catalog) item.itemCode: item.disabled,
      };
      final offers = await _db.getCachedStockOffers(
        owner: owner,
        customer: customer ?? '',
      );
      for (final entry in offers.reversed) {
        if (entry.item.itemCode == itemCode) {
          return _withCatalogDisabled(entry.item, disabledMap);
        }
      }
      final match = catalog.where((e) => e.itemCode == itemCode).toList();
      if (match.isNotEmpty) {
        final stockMap = await _buildStockMap(owner, [itemCode]);
        return match.first.toStockItem(
          customer: customer,
          stock: stockMap[itemCode],
          warehouses: await _db.getCachedWarehouses(owner: owner),
        );
      }
      rethrow;
    }
  }

  StockItem _withCatalogDisabled(
    StockItem item,
    Map<String, bool> disabledMap,
  ) {
    final disabled = disabledMap[item.itemCode];
    if (disabled == null || disabled == item.disabled) return item;
    return item.copyWith(disabled: disabled);
  }

  Future<StockSearchResult?> _offlineSearch({
    String? query,
    String? barcode,
    String? customer,
    bool activeOnly = true,
  }) async {
    final OwnerScope owner;
    try {
      owner = _requireOwner();
    } on StateError {
      return null;
    }
    final hasQuery = (query != null && query.isNotEmpty);
    final hasBarcode = (barcode != null && barcode.isNotEmpty);
    final warehouses = await _db.getCachedWarehouses(owner: owner);
    final catalog = await _db.getCachedCatalogItems(owner: owner);
    final disabledMap = {
      for (final item in catalog) item.itemCode: item.disabled,
    };
    final offers = await _db.getCachedStockOffers(
      owner: owner,
      customer: customer ?? '',
    );
    final matchedOffers = offers.where((entry) {
      final item = _withCatalogDisabled(entry.item, disabledMap);
      if (activeOnly && item.disabled) return false;
      if (hasBarcode) return item.matchesBarcode(barcode);
      if (hasQuery) return item.matches(query);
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
        items: matchedOffers
            .map((e) => _withCatalogDisabled(e.item, disabledMap))
            .toList(),
        customer: customer,
        warehouses: warehouses,
        syncedAt: syncedAt,
        fromCache: true,
      );
    }
    if (catalog.isEmpty) {
      if (offers.isEmpty) return null;
      DateTime? syncedAt;
      for (final entry in offers) {
        if (syncedAt == null || entry.syncedAt.isAfter(syncedAt)) {
          syncedAt = entry.syncedAt;
        }
      }
      return StockSearchResult(
        items: const [],
        customer: customer,
        warehouses: warehouses,
        syncedAt: syncedAt,
        fromCache: true,
      );
    }
    final matchedCatalog = catalog
        .where((item) {
          if (activeOnly && item.disabled) return false;
          if (hasBarcode) {
            return item.barcodeText
                    .split(' ')
                    .any((code) => code == barcode.toLowerCase()) ||
                item.itemCode.toLowerCase() == barcode.toLowerCase();
          }
          if (hasQuery) return item.matches(query);
          return true;
        })
        .take(50)
        .toList();
    if (matchedCatalog.isEmpty) {
      return StockSearchResult(
        items: const [],
        customer: customer,
        warehouses: warehouses,
        syncedAt: await _db.catalogSyncedAt(owner: owner),
        fromCache: true,
      );
    }
    final stockMap = await _buildStockMap(
      owner,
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
      syncedAt: await _db.catalogSyncedAt(owner: owner),
      fromCache: true,
    );
  }

  Future<Map<String, StockInfo>> _buildStockMap(
    OwnerScope owner,
    List<String> itemCodes,
  ) async {
    final warehouses = await _db.getCachedWarehouses(owner: owner);
    final snapshots = await _db.getCachedStockSnapshots(owner: owner);
    final result = <String, StockInfo>{};
    for (final itemCode in itemCodes) {
      final rows = <StockWarehouseRow>[];
      var totalActual = 0.0;
      var totalReserved = 0.0;
      var totalAvailable = 0.0;
      var totalProjected = 0.0;
      for (final warehouse in warehouses) {
        final snapshot = snapshots
            .where(
              (r) => r.itemCode == itemCode && r.warehouse == warehouse.name,
            )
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
    ref.watch(currentOwnerProvider),
  ),
);
