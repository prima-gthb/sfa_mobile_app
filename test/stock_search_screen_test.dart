import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/stock.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/stock/stock_repository.dart';
import 'package:sfa_mobile/features/stock/stock_search_screen.dart';

import 'support/test_owner.dart';

class _DummyApi extends SfaApi {
  _DummyApi()
    : super(
        ApiClient(
          serverUrl: 'https://example.test',
          tokenReader: () async => null,
        ),
      );
}

class _RecordingStockRepository extends StockRepository {
  _RecordingStockRepository(this._items, AppDatabase db)
    : super(_DummyApi(), db, testOwner);

  final List<StockItem> _items;
  bool? lastActiveOnly;
  String? lastQuery;

  @override
  Future<StockSearchResult> search({
    String? query,
    String? barcode,
    String? customer,
    double qty = 1,
    String? uom,
    String? warehouse,
    bool activeOnly = true,
  }) async {
    lastActiveOnly = activeOnly;
    lastQuery = query;
    final term = (barcode ?? query ?? '').trim();
    return StockSearchResult(
      items: _items.where((item) {
        if (activeOnly && item.disabled) return false;
        if (term.isEmpty) return true;
        return item.matches(term) || item.matchesBarcode(term);
      }).toList(),
      customer: customer,
    );
  }
}

List<StockItem> _items() => const [
  StockItem(
    itemCode: 'A1',
    itemName: 'Kopi Aktif',
    stockUom: 'Nos',
    barcodes: [ItemBarcodeInfo(barcode: '899A1', uom: 'Nos')],
  ),
  StockItem(
    itemCode: 'B2',
    itemName: 'Teh Nonaktif',
    stockUom: 'Nos',
    disabled: true,
    barcodes: [ItemBarcodeInfo(barcode: '899B2', uom: 'Nos')],
  ),
];

void main() {
  testWidgets(
    'Cek Stok: toggle aktif default ON, badge nonaktif, debounce 300ms',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final repo = _RecordingStockRepository(_items(), db);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [stockRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const StockSearchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hanya produk aktif'), findsOneWidget);
      expect(find.byKey(const Key('stockScanButton')), findsOneWidget);
      expect(repo.lastActiveOnly, isTrue);
      expect(find.text('Kopi Aktif'), findsOneWidget);
      expect(find.text('Teh Nonaktif'), findsNothing);
      expect(find.text('Nonaktif'), findsNothing);

      await tester.tap(find.byKey(const Key('stockActiveOnlySwitch')));
      await tester.pumpAndSettle();
      expect(repo.lastActiveOnly, isFalse);
      expect(find.text('Teh Nonaktif'), findsOneWidget);
      expect(find.text('Nonaktif'), findsOneWidget);

      final before = repo.lastQuery;
      await tester.enterText(
        find.byKey(const Key('stockSearchField')),
        '899B2',
      );
      await tester.pump(const Duration(milliseconds: 299));
      expect(repo.lastQuery, before);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(repo.lastQuery, '899B2');
      expect(find.text('Teh Nonaktif'), findsOneWidget);
    },
  );

  testWidgets('Cek Stok: scanner keyboard (Enter) memicu pencarian', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = _RecordingStockRepository(_items(), db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [stockRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const StockSearchScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = repo.lastQuery;
    await tester.enterText(find.byKey(const Key('stockSearchField')), '899A1');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(repo.lastQuery, isNot(before));
    expect(repo.lastQuery, '899A1');
  });

  testWidgets('Cek Stok mode pilih menolak item nonaktif', (tester) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = _RecordingStockRepository(_items(), db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [stockRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const StockSearchScreen(pickMode: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stockActiveOnlySwitch')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teh Nonaktif'));
    await tester.pump();
    expect(find.text('Item nonaktif tidak dapat ditambahkan.'), findsOneWidget);
  });
}
