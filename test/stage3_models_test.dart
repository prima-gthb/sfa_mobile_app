import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/credit.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/models/stock.dart';
import 'package:sfa_mobile/core/models/sync.dart';

Map<String, dynamic> _stockJson({double rate = 9000, bool promo = true}) => {
      'item_code': 'ITEM-1',
      'item_name': 'Produk Uji',
      'stock_uom': 'Nos',
      'is_stock_item': 1,
      'barcodes': [
        {'barcode': '8991234567890', 'barcode_type': 'EAN', 'uom': 'Nos'},
      ],
      'uoms': [
        {'uom': 'Nos', 'conversion_factor': 1},
        {'uom': 'Box', 'conversion_factor': 12},
      ],
      'price': {
        'price_list': 'Standard Selling',
        'currency': 'IDR',
        'price_list_rate': 10000,
        'rate': rate,
        'discount_percentage': 10,
        'discount_amount': 1000,
        'uom': 'Nos',
        'conversion_factor': 1,
        'has_pricing_rule': 1,
      },
      'promo': {
        'has_promo': promo,
        'rules': [
          {
            'name': 'PRLE-0001',
            'title': 'Promo 10%',
            'description': 'Diskon 10% min 5',
            'discount_percentage': 10,
            'min_qty': 5,
            'valid_upto': '2027-01-01',
          },
        ],
        'free_items': [],
      },
      'stock': {
        'actual_qty': 10,
        'reserved_qty': 2,
        'available_qty': 8,
        'projected_qty': 8,
        'uom': 'Nos',
        'conversion_factor': 1,
        'available_in_uom': 8,
        'by_warehouse': [
          {
            'warehouse': 'WH-1',
            'warehouse_name': 'Gudang 1',
            'company': 'PP',
            'actual_qty': 10,
            'reserved_qty': 2,
            'available_qty': 8,
            'projected_qty': 8,
            'uom': 'Nos',
            'available_in_uom': 8,
          },
        ],
      },
    };

void main() {
  test('StockItem membaca harga, promo dan stok per gudang', () {
    final item = StockItem.fromJson(_stockJson());
    expect(item.itemCode, 'ITEM-1');
    expect(item.displayUom, 'Nos');
    expect(item.price?.rate, 9000);
    expect(item.price?.hasDiscount, isTrue);
    expect(item.promo.hasPromo, isTrue);
    expect(item.promo.rules.single.title, 'Promo 10%');
    expect(item.promo.rules.single.minQty, 5);
    expect(item.stock?.availableQty, 8);
    expect(item.stock?.byWarehouse.single.warehouse, 'WH-1');
    expect(item.availableQty, 8);
    expect(item.matches('produk'), isTrue);
    expect(item.matchesBarcode('8991234567890'), isTrue);
    final roundTrip = StockItem.fromJson(item.toJson());
    expect(roundTrip.itemCode, item.itemCode);
    expect(roundTrip.price?.rate, 9000);
    expect(roundTrip.stock?.availableQty, 8);
  });

  test('StockSearchResult menentukan data kedaluwarsa', () {
    final result = StockSearchResult(
      items: [StockItem.fromJson(_stockJson(promo: false))],
      syncedAt: DateTime(2026, 1, 1, 8),
      fromCache: true,
    );
    expect(result.isStale(24, now: DateTime(2026, 1, 1, 20)), isFalse);
    expect(result.isStale(24, now: DateTime(2026, 1, 3, 9)), isTrue);
    expect(result.items.single.promo.hasPromo, isFalse);
  });

  test('SalesOrder, OrderWarning dan CreditStatus diparsing', () {
    final result = OrderResult.fromJson({
      'order': {
        'name': 'SAL-ORD-0001',
        'customer': 'CUST-1',
        'customer_name': 'Toko Makmur',
        'docstatus': 0,
        'status': 'Draft',
        'workflow_state': 'Draf',
        'currency': 'IDR',
        'grand_total': 54000,
        'custom_sfa_uuid': 'uuid-1',
        'custom_sfa_store_visit': 'SV-1',
        'items': [
          {
            'item_code': 'ITEM-1',
            'item_name': 'Produk Uji',
            'qty': 6,
            'uom': 'Nos',
            'rate': 9000,
            'price_list_rate': 10000,
            'discount_percentage': 10,
            'amount': 54000,
          },
        ],
      },
      'warnings': [
        {
          'type': 'credit',
          'code': 'credit_limit_exceeded',
          'message': 'Limit piutang terlampaui',
          'credit_limit': 50000,
          'outstanding': 0,
          'order_total': 54000,
        },
      ],
      'credit': {
        'customer': 'CUST-1',
        'credit_limit': 50000,
        'outstanding': 0,
        'projected_outstanding': 54000,
        'exceeded': 1,
        'credit_limit_action': 'Warn',
      },
      'conflict': 0,
    });
    expect(result.order.name, 'SAL-ORD-0001');
    expect(result.order.isDraft, isTrue);
    expect(result.order.isClosed, isFalse);
    expect(result.order.items.single.rate, 9000);
    expect(result.order.displayTotal, 54000);
    expect(result.warnings.single.isCredit, isTrue);
    expect(result.credit?.exceeded, isTrue);
    expect(result.credit?.isBlockAction, isFalse);
    expect(result.conflict, isFalse);

    final credit = CreditStatus.fromJson({
      'customer': 'CUST-1',
      'credit_limit': 50000,
      'outstanding': 20000,
      'remaining': 30000,
      'exceeded': 0,
      'credit_limit_action': 'Block',
    });
    expect(credit.hasLimit, isTrue);
    expect(credit.isBlockAction, isTrue);
  });

  test('SyncPushResult membaca hasil per operasi', () {
    final result = SyncPushResult.fromJson({
      'results': [
        {
          'op_uuid': 'op-1',
          'type': 'sales_order',
          'status': 'success',
          'data': {
            'order': {
              'name': 'SAL-ORD-0002',
              'customer': 'CUST-1',
              'grand_total': 9000,
            },
            'warnings': [],
          },
        },
        {
          'op_uuid': 'op-2',
          'type': 'sales_order',
          'status': 'conflict',
          'data': {
            'order': {'name': 'SAL-ORD-0003', 'customer': 'CUST-1'},
            'conflict': true,
          },
        },
      ],
      'summary': {
        'total': 2,
        'success': 1,
        'exists': 0,
        'conflict': 1,
        'failed': 0,
      },
    });
    expect(result.total, 2);
    expect(result.succeeded, 1);
    expect(result.conflict, 1);
    expect(result.results.first.isSuccess, isTrue);
    expect(result.results.first.orderResult?.order.name, 'SAL-ORD-0002');
    expect(result.results.last.isConflict, isTrue);
    expect(result.results.last.orderResult?.conflict, isTrue);
  });
}
