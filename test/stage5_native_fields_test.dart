import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/outlet_history.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/models/stock.dart';

void main() {
  test('WarehouseInfo dan StockWarehouseRow membaca Warehouse Type native', () {
    final warehouse = WarehouseInfo.fromJson({
      'name': 'WH-Vehicle - PP',
      'warehouse_name': 'WH-Vehicle',
      'company': 'Prima Plantation',
      'warehouse_type': 'Vehicle',
    });
    expect(warehouse.isVehicle, isTrue);
    expect(warehouse.toJson()['warehouse_type'], 'Vehicle');
    expect(warehouse.toJson().containsKey('custom_sfa_is_vehicle_warehouse'), isFalse);

    final regular = WarehouseInfo.fromJson({
      'name': 'WH-Main - PP',
      'warehouse_name': 'WH-Main',
      'warehouse_type': 'Storage',
    });
    expect(regular.isVehicle, isFalse);

    final stockRow = StockWarehouseRow.fromJson({
      'warehouse': 'WH-Vehicle - PP',
      'warehouse_name': 'WH-Vehicle',
      'warehouse_type': 'Vehicle',
      'available_qty': 4,
    });
    expect(stockRow.isVehicle, isTrue);
    expect(stockRow.toJson()['warehouse_type'], 'Vehicle');
  });

  test('CanvassStockEntry memakai Stock Entry Type dan canvass_purpose', () {
    final derived = CanvassStockEntry.fromJson({
      'name': 'MAT-STE-1',
      'stock_entry_type': 'SFA Canvass Return',
      'purpose': 'Material Transfer',
    });
    expect(derived.stockEntryType, 'SFA Canvass Return');
    expect(derived.purpose, 'Return');

    final explicit = CanvassStockEntry.fromJson({
      'name': 'MAT-STE-2',
      'stock_entry_type': 'SFA Canvass Load',
      'canvass_purpose': 'Load',
    });
    expect(explicit.purpose, 'Load');

    final warehouses = CanvassVehicleWarehouse.fromJson({
      'name': 'WH-Vehicle - PP',
      'warehouse_type': 'Vehicle',
    });
    expect(warehouses.isVehicle, isTrue);
  });

  test('SalesOrder dan riwayat outlet membaca sales_person native', () {
    final order = SalesOrder.fromJson({
      'name': 'SAL-ORD-1',
      'customer': 'CUST-1',
      'sales_person': 'SP-1',
      'grand_total': 10000,
    });
    expect(order.salesPerson, 'SP-1');
    expect(order.toJson()['sales_person'], 'SP-1');
    expect(order.toJson().containsKey('custom_sfa_sales_person'), isFalse);

    final history = OutletHistory.fromJson({
      'customer': 'CUST-1',
      'orders': [
        {'name': 'SAL-ORD-1', 'sales_person': 'SP-1'},
      ],
      'invoices': [
        {'name': 'ACC-SINV-1', 'sales_person': 'SP-1'},
      ],
    });
    expect(history.orders.single.salesPerson, 'SP-1');
    expect(history.invoices.single.salesPerson, 'SP-1');
  });
}
