import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/stock.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/stock/stock_repository.dart';

class _FakeSfaApi extends SfaApi {
  _FakeSfaApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  StockSearchResult? searchResult;
  ApiException? searchError;
  StockItem? itemDetailResult;
  ApiException? itemDetailError;
  SyncPullData? syncPullResult;

  @override
  Future<StockSearchResult> searchStock({
    String? search,
    String? barcode,
    String? customer,
    String? warehouse,
    double qty = 1,
    String? uom,
    int limit = 30,
  }) async {
    if (searchError != null) throw searchError!;
    return searchResult!;
  }

  @override
  Future<StockItem> stockItemDetail(
    String itemCode, {
    String? customer,
    String? warehouse,
    double qty = 1,
    String? uom,
  }) async {
    if (itemDetailError != null) throw itemDetailError!;
    return itemDetailResult!;
  }
}

StockItem _item(String code, {String name = 'Produk', double rate = 9000}) => StockItem(
      itemCode: code,
      itemName: name,
      stockUom: 'Nos',
      uoms: const [
        ItemUomInfo(uom: 'Nos', conversionFactor: 1),
        ItemUomInfo(uom: 'Box', conversionFactor: 12),
      ],
      barcodes: [
        ItemBarcodeInfo(barcode: '899$code', uom: 'Nos'),
      ],
      price: PriceInfo(
        priceList: 'Standard Selling',
        currency: 'IDR',
        priceListRate: 10000,
        rate: rate,
        discountPercentage: 10,
        discountAmount: 1000,
        uom: 'Nos',
      ),
      stock: const StockInfo(
        actualQty: 10,
        availableQty: 8,
        availableInUom: 8,
        uom: 'Nos',
      ),
    );

void main() {
  test('search online menyimpan cache lalu fallback offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = StockRepository(api, db);
    final syncedAt = DateTime(2026, 2, 1, 9, 30);
    api.searchResult = StockSearchResult(
      items: [_item('A1', name: 'Kopi Bubuk'), _item('B2', name: 'Teh Celup')],
      customer: 'CUST-1',
      syncedAt: syncedAt,
    );

    final online = await repo.search(query: 'kopi', customer: 'CUST-1');
    expect(online.fromCache, isFalse);
    expect(online.items.length, 2);

    api.searchError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final offline = await repo.search(query: 'kopi', customer: 'CUST-1');
    expect(offline.fromCache, isTrue);
    expect(offline.items.single.itemCode, 'A1');
    expect(offline.syncedAt, syncedAt);
    expect(offline.items.single.price?.rate, 9000);

    final byBarcode = await repo.search(barcode: '899B2', customer: 'CUST-1');
    expect(byBarcode.fromCache, isTrue);
    expect(byBarcode.items.single.itemCode, 'B2');

    // Outlet lain tidak memakai harga outlet CUST-1; fallback ke katalog (kosong) -> error.
    await expectLater(
      repo.search(query: 'kopi', customer: 'CUST-2'),
      throwsA(isA<ApiException>()),
    );
  });

  test('fallback katalog + snapshot stok dari sync pull', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = StockRepository(api, db);
    final syncedAt = DateTime(2026, 2, 1, 10);
    await db.cacheCatalogItems(
      const [
        CatalogItem(
          itemCode: 'A1',
          itemName: 'Kopi Bubuk',
          stockUom: 'Nos',
          uoms: [ItemUomInfo(uom: 'Nos', conversionFactor: 1)],
          barcodes: [ItemBarcodeInfo(barcode: '899A1', uom: 'Nos')],
        ),
      ],
      syncedAt: syncedAt,
    );
    await db.cacheWarehouses(
      const [
        WarehouseInfo(name: 'WH-A', warehouseName: 'Gudang A', company: 'PP'),
        WarehouseInfo(name: 'WH-B', warehouseName: 'Gudang B', company: 'PP'),
      ],
      syncedAt: syncedAt,
    );
    await db.cacheStockSnapshots(
      const [
        StockSnapshotRow(
          itemCode: 'A1',
          warehouse: 'WH-A',
          actualQty: 10,
          reservedQty: 2,
          availableQty: 8,
          projectedQty: 8,
        ),
      ],
      syncedAt: syncedAt,
    );

    api.searchError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final offline = await repo.search(query: 'kopi', customer: 'CUST-1');
    expect(offline.fromCache, isTrue);
    expect(offline.items.single.itemCode, 'A1');
    expect(offline.items.single.price, isNull);
    expect(offline.items.single.stock?.availableQty, 8);
    expect(offline.items.single.stock?.byWarehouse.length, 2);
    expect(offline.syncedAt, syncedAt);
    final whA = offline.items.single.stock!.byWarehouse
        .firstWhere((row) => row.warehouse == 'WH-A');
    expect(whA.availableQty, 8);
    final whB = offline.items.single.stock!.byWarehouse
        .firstWhere((row) => row.warehouse == 'WH-B');
    expect(whB.availableQty, 0);

    api.itemDetailError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final detail = await repo.itemDetail('A1', customer: 'CUST-1');
    expect(detail.itemCode, 'A1');
    expect(detail.stock?.availableQty, 8);
  });
}
