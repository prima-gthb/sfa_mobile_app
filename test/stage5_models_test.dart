import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/printer/receipt_builder.dart';
import 'package:sfa_mobile/core/printer/receipt_data.dart';

Map<String, dynamic> _invoiceJson({
  String name = 'ACC-SINV-1',
  bool isReturn = false,
  double qty = 2,
  double total = 20000,
  double outstanding = 20000,
}) =>
    {
      'name': name,
      'custom_sfa_uuid': 'uid-inv',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'posting_date': '2026-12-29',
      'due_date': '2026-12-29',
      'status': 'Unpaid',
      'docstatus': 1,
      'is_return': isReturn ? 1 : 0,
      'return_against': isReturn ? 'ACC-SINV-1' : null,
      'currency': 'IDR',
      'grand_total': total,
      'rounded_total': total,
      'outstanding_amount': outstanding,
      'paid_amount': 0,
      'update_stock': 1,
      'set_warehouse': 'WH-Vehicle - PP',
      'custom_sfa_canvass_session': 'CS-2026-00001',
      'sales_person': 'SP-CV',
      'items': [
        {
          'item_code': 'ITEM-1',
          'item_name': 'Kopi Bubuk',
          'qty': qty,
          'uom': 'Nos',
          'rate': 10000,
          'amount': total,
          'warehouse': 'WH-Vehicle - PP',
        },
      ],
      'payments': [
        {
          'name': 'ACC-PAY-1',
          'mode_of_payment': 'Cash',
          'docstatus': 1,
          'status': 'Submitted',
          'received_amount': 20000,
          'allocated_amount': 20000,
        },
      ],
    };

Map<String, dynamic> _sessionJson({String status = 'Open'}) => {
      'name': 'CS-2026-00001',
      'uuid': 'uid-session',
      'session_date': '2026-12-29',
      'sales_person': 'SP-CV',
      'sales_person_name': 'Canvasser Satu',
      'employee': 'EMP-1',
      'user': 'cv@example.com',
      'company': 'Prima Plantation',
      'vehicle_warehouse': 'WH-Vehicle - PP',
      'vehicle_warehouse_name': 'WH-Vehicle',
      'status': status,
      'opened_at': '2026-12-29 08:00:00',
      'opening_cash': 50000,
      'total_invoiced': 20000,
      'total_collected': 20000,
      'total_returns': 0,
      'cash_collected': 20000,
      'cash_expected': 70000,
      'deposited_amount': status == 'Open' ? 0 : 70000,
      'variance_amount': 0,
      'invoice_count': 1,
      'return_count': 0,
      'payment_count': 1,
      'load_stock_entry': 'MAT-STE-1',
      'stock_entries': [
        {
          'name': 'MAT-STE-1',
          'custom_sfa_uuid': 'uid-se',
          'stock_entry_type': 'SFA Canvass Load',
          'purpose': 'Material Transfer',
          'from_warehouse': 'WH-Main - PP',
          'to_warehouse': 'WH-Vehicle - PP',
          'docstatus': 1,
          'items': [
            {'item_code': 'ITEM-1', 'qty': 5, 'uom': 'Nos'},
          ],
        },
      ],
      'deposits': status == 'Open'
          ? []
          : [
              {'mode_of_payment': 'Cash', 'amount': 70000},
            ],
      'invoices': [_invoiceJson()],
      'returns': [
        _invoiceJson(name: 'ACC-SINV-2', isReturn: true, qty: -1, total: -10000),
      ],
      'payments': [
        {
          'name': 'ACC-PAY-1',
          'party_name': 'Toko Makmur',
          'mode_of_payment': 'Cash',
          'received_amount': 20000,
          'docstatus': 1,
        },
      ],
    };

void main() {
  test('model canvass session, invoice, stock entry dan mutasi', () {
    final session = CanvassSession.fromJson(_sessionJson(status: 'Closed'));
    expect(session.name, 'CS-2026-00001');
    expect(session.isClosed, isTrue);
    expect(session.vehicleWarehouse, 'WH-Vehicle - PP');
    expect(session.cashExpected, 70000);
    expect(session.loadStockEntry, 'MAT-STE-1');
    expect(session.stockEntries.single.purpose, 'Load');
    expect(session.stockEntries.single.stockEntryType, 'SFA Canvass Load');
    expect(session.stockEntries.single.items.single.qty, 5);
    expect(session.deposits.single.amount, 70000);
    expect(session.invoices.single.name, 'ACC-SINV-1');
    expect(session.returns.single.isReturn, isTrue);
    expect(session.payments.single.partyName, 'Toko Makmur');

    final invoice = CanvassInvoice.fromJson(_invoiceJson());
    expect(invoice.name, 'ACC-SINV-1');
    expect(invoice.isSubmitted, isTrue);
    expect(invoice.updateStock, isTrue);
    expect(invoice.setWarehouse, 'WH-Vehicle - PP');
    expect(invoice.session, 'CS-2026-00001');
    expect(invoice.items.single.itemName, 'Kopi Bubuk');
    expect(invoice.payments.single.allocatedAmount, 20000);
    expect(invoice.salesPerson, 'SP-CV');

    final warehouses = CanvassWarehouses.fromJson({
      'warehouses': [
        {'name': 'WH-Main - PP', 'warehouse_name': 'WH-Main', 'is_vehicle': false},
        {'name': 'WH-Vehicle - PP', 'warehouse_name': 'WH-Vehicle', 'warehouse_type': 'Vehicle'},
      ],
      'vehicle_warehouses': [
        {'name': 'WH-Vehicle - PP', 'warehouse_name': 'WH-Vehicle', 'is_vehicle': true},
      ],
    });
    expect(warehouses.vehicleWarehouses.single.name, 'WH-Vehicle - PP');
    expect(warehouses.warehouses, hasLength(2));

    final stock = CanvassStockResult.fromJson({
      'warehouse': 'WH-Vehicle - PP',
      'items': [
        {
          'item_code': 'ITEM-1',
          'item_name': 'Kopi Bubuk',
          'uom': 'Nos',
          'actual_qty': 3,
          'available_qty': 3,
        },
      ],
    });
    expect(stock.items.single.actualQty, 3);

    final history = CanvassHistory.fromJson({
      'sessions': [_sessionJson()],
      'invoices': [_invoiceJson(), _invoiceJson(name: 'ACC-SINV-2', isReturn: true)],
    });
    expect(history.sessions, hasLength(1));
    expect(history.invoices, hasLength(2));

    const profile = UserProfile(user: 'u', fullName: 'U', roles: ['Stock User', 'Canvasser']);
    expect(profile.isStockUser, isTrue);
    expect(profile.isCanvasser, isTrue);
  });

  test('receipt 58mm preview dan ESC/POS bytes', () async {
    final invoice = CanvassInvoice.fromJson(_invoiceJson());
    final data = ReceiptData.fromInvoice(invoice, companyName: 'Prima Plantation');
    final lines = data.previewLines();
    expect(lines.first.trim(), 'NOTA PENJUALAN');
    expect(lines.any((line) => line.contains('ACC-SINV-1')), isTrue);
    expect(lines.any((line) => line.contains('Toko Makmur')), isTrue);
    expect(lines.any((line) => line.contains('Kopi Bubuk')), isTrue);
    expect(lines.any((line) => line.contains('Total') && line.contains('20,000')), isTrue);
    expect(lines.any((line) => line.contains('Sisa')), isTrue);
    expect(lines.every((line) => line.length <= 32), isTrue);
    expect(data.previewText(), contains('NOTA PENJUALAN'));

    final returnInvoice = CanvassInvoice.fromJson(
      _invoiceJson(name: 'ACC-SINV-2', isReturn: true, qty: -1, total: -10000, outstanding: -10000),
    );
    final returnData = ReceiptData.fromInvoice(returnInvoice);
    expect(returnData.previewLines().first.trim(), 'NOTA RETUR');
    expect(returnData.previewText(), contains('Retur dari: ACC-SINV-1'));

    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await buildEscPosReceipt(data);
    expect(bytes, isNotEmpty);
    expect(bytes.length, greaterThan(20));
  });

  test('receipt printer menangani kutip melengkung, emoji, dan huruf non-Latin', () async {
    const data = ReceiptData(
      title: 'NOTA PENJUALAN',
      invoiceName: 'ACC-SINV-SPECIAL',
      dateText: '2027-01-02',
      customerName: 'Warung “Bu Sri” 🚀 東京',
      customerId: 'CUST-SPECIAL',
      companyName: 'Prima “Plantation” 🌱',
      currency: 'IDR',
      items: [
        ReceiptItem(
          name: 'Kopi ‘Arabica’ ☕ 特選',
          qty: 1,
          uom: 'Nos',
          rate: 10000,
          amount: 10000,
        ),
      ],
      total: 10000,
      paid: 10000,
      outstanding: 0,
    );

    expect(
      sanitizeReceiptText('Warung “Bu Sri” ‘Arabica’ — ☕ 東京'),
      'Warung "Bu Sri" \'Arabica\' - ? ??',
    );
    expect(data.customerName, 'Warung “Bu Sri” 🚀 東京');

    TestWidgetsFlutterBinding.ensureInitialized();
    final bytes = await buildEscPosReceipt(data);
    expect(bytes, isNotEmpty);
    expect(bytes.length, greaterThan(20));
  });

  test('SfaApi canvass: endpoint dan envelope', () async {
    final requests = <RequestOptions>[];
    final adapter = _FakeAdapter((options) async {
      requests.add(options);
      final path = options.path;
      if (path.endsWith('canvass.current')) {
        return _json({
          'status': 'success',
          'data': {'session': _sessionJson()},
        });
      }
      if (path.endsWith('canvass.session_open')) {
        return _json({
          'status': 'conflict',
          'message': 'Payload berbeda',
          'data': {'conflict': true, 'session': _sessionJson()},
        });
      }
      if (path.endsWith('canvass.invoice')) {
        return _json({
          'status': 'success',
          'data': {'conflict': false, 'invoice': _invoiceJson()},
        });
      }
      if (path.endsWith('canvass.create_return')) {
        return _json({
          'status': 'exists',
          'data': {
            'conflict': false,
            'invoice': _invoiceJson(name: 'ACC-SINV-2', isReturn: true, qty: -1),
          },
        });
      }
      if (path.endsWith('canvass.payment')) {
        return _json({
          'status': 'success',
          'data': {
            'conflict': false,
            'payment': {
              'name': 'ACC-PAY-1',
              'party': 'CUST-1',
              'received_amount': 20000,
              'custom_sfa_canvass_session': 'CS-2026-00001',
            },
          },
        });
      }
      if (path.endsWith('canvass.stock_load')) {
        return _json({
          'status': 'success',
          'data': {
            'conflict': false,
            'stock_entry': {
              'name': 'MAT-STE-1',
              'stock_entry_type': 'SFA Canvass Load',
              'canvass_purpose': 'Load',
              'docstatus': 1,
            },
            'session': _sessionJson(),
          },
        });
      }
      if (path.endsWith('canvass.invoice_detail')) {
        return _json({
          'status': 'success',
          'data': {'invoice': _invoiceJson()},
        });
      }
      return _json({'status': 'success', 'data': {}});
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final api = SfaApi(
      ApiClient(
        serverUrl: 'https://erp.example.com',
        tokenReader: () async => 'token',
        dio: dio,
      ),
    );

    final current = await api.canvassCurrent();
    expect(current?.name, 'CS-2026-00001');
    expect(requests.last.uri.path, contains('/api/method/sfa_mobile.api.v1.canvass.current'));

    final opened = await api.canvassSessionOpen({'uuid': 'u1', 'vehicle_warehouse': 'WH'});
    expect(opened.isConflict, isTrue);
    expect(opened.session?.name, 'CS-2026-00001');

    final invoice = await api.canvassCreateInvoice({'uuid': 'u2'});
    expect(invoice.isSuccess, isTrue);
    expect(invoice.invoice?.items.single.rate, 10000);

    final returned = await api.canvassCreateReturn({'uuid': 'u3'});
    expect(returned.status, 'exists');
    expect(returned.invoice?.isReturn, isTrue);

    final payment = await api.canvassCreatePayment({'uuid': 'u4'});
    expect(payment.isSuccess, isTrue);
    expect(payment.payment?.name, 'ACC-PAY-1');

    final load = await api.canvassStockLoad({'uuid': 'u5'});
    expect(load.isSuccess, isTrue);
    expect(load.stockEntry?.name, 'MAT-STE-1');
    expect(load.session?.isOpen, isTrue);

    final detail = await api.canvassInvoiceDetail('ACC-SINV-1');
    expect(detail.name, 'ACC-SINV-1');
    expect(requests.last.uri.queryParameters['name'], 'ACC-SINV-1');
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
