import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/printer/receipt_data.dart';

void main() {
  test('CanvassInvoice memetakan DPP dan PPN dari server', () {
    final invoice = CanvassInvoice.fromJson({
      'name': 'ACC-SINV-TAX-1',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'currency': 'IDR',
      'net_total': 10000,
      'total_taxes_and_charges': 1100,
      'grand_total': 11100,
      'outstanding_amount': 11100,
      'docstatus': 1,
      'posting_date': '2027-01-01',
      'items': [
        {
          'item_code': 'A1',
          'item_name': 'Kopi Bubuk',
          'qty': 1,
          'uom': 'Nos',
          'rate': 10000,
          'amount': 10000,
        },
      ],
    });
    expect(invoice.netTotal, 10000);
    expect(invoice.totalTaxesAndCharges, 1100);
    expect(invoice.grandTotal, 11100);

    final data = ReceiptData.fromInvoice(invoice);
    final lines = data.previewLines();
    expect(
      lines.any((line) => line.contains('DPP') && line.contains('10,000')),
      isTrue,
    );
    expect(
      lines.any((line) => line.contains('PPN') && line.contains('1,100')),
      isTrue,
    );
    expect(
      lines.any((line) => line.contains('Total') && line.contains('11,100')),
      isTrue,
    );
    expect(lines.every((line) => line.length <= 32), isTrue);
  });

  test('nota 58mm order menampilkan DPP, PPN, total dan label estimasi', () {
    final order = SalesOrder.fromJson({
      'name': 'SAL-ORD-TAX-1',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'currency': 'IDR',
      'docstatus': 0,
      'status': 'Draft',
      'workflow_state': 'Draf',
      'net_total': 20000,
      'total_taxes_and_charges': 2200,
      'grand_total': 22200,
      'items': [
        {
          'item_code': 'A1',
          'item_name': 'Kopi Bubuk',
          'qty': 2,
          'uom': 'Nos',
          'rate': 10000,
          'amount': 20000,
        },
      ],
    });
    final synced = ReceiptData.fromSalesOrder(
      order,
      companyName: 'Prima Plantation',
    );
    final syncedLines = synced.previewLines();
    expect(
      syncedLines.any(
        (line) => line.contains('DPP') && line.contains('20,000'),
      ),
      isTrue,
    );
    expect(
      syncedLines.any((line) => line.contains('PPN') && line.contains('2,200')),
      isTrue,
    );
    expect(
      syncedLines.any(
        (line) => line.contains('Total') && line.contains('22,200'),
      ),
      isTrue,
    );
    expect(synced.previewText(), isNot(contains('ESTIMASI')));
    expect(syncedLines.every((line) => line.length <= 32), isTrue);

    final estimate = ReceiptData.fromSalesOrder(
      order,
      companyName: 'Prima Plantation',
      isEstimate: true,
      offlineUuid: 'local-tax-1',
    );
    final estimateLines = estimate.previewLines();
    expect(estimate.previewText(), contains('ESTIMASI'));
    expect(estimateLines.any((line) => line.contains('DPP (est.)')), isTrue);
    expect(estimateLines.any((line) => line.contains('PPN (est.)')), isTrue);
    expect(estimate.previewText(), contains('UUID: local-tax-1'));
    expect(estimateLines.every((line) => line.length <= 32), isTrue);

    final pending = SalesOrder.fromJson({
      'name': 'local-tax-2',
      'customer': 'CUST-1',
      'status': 'Estimasi',
      'workflow_state': 'Offline',
      'docstatus': 0,
      'items': [
        {'item_code': 'A1', 'item_name': 'Kopi Bubuk', 'qty': 1, 'uom': 'Nos'},
      ],
    });
    final pendingData = ReceiptData.fromSalesOrder(pending, isEstimate: true);
    expect(pendingData.previewText(), contains('PPN (est.)'));
    expect(pendingData.previewText(), contains('dihitung server'));
    expect(pendingData.previewText(), contains('Total dihitung saat sinkron'));
  });

  test('nota offline canvass memakai label estimasi DPP dan PPN', () {
    final data = ReceiptData.fromOfflineOutbox(
      opType: 'canvass_invoice',
      opUuid: 'off-tax-1',
      payload: {
        'customer': 'CUST-1',
        'session': 'CS-1',
        'client_created_at': '2027-01-01T08:00:00Z',
        'items': [
          {
            'item_code': 'A1',
            'item_name': 'Kopi Bubuk',
            'qty': 2,
            'uom': 'Nos',
            'rate': 10000,
          },
        ],
      },
    );
    final lines = data.previewLines();
    expect(data.previewText(), contains('ESTIMASI OFFLINE'));
    expect(data.previewText(), contains('UUID: off-tax-1'));
    expect(
      lines.any(
        (line) => line.contains('DPP (est.)') && line.contains('20,000'),
      ),
      isTrue,
    );
    expect(
      lines.any(
        (line) =>
            line.contains('PPN (est.)') && line.contains('dihitung server'),
      ),
      isTrue,
    );
    expect(data.previewText(), contains('Total dihitung saat sinkron'));
    expect(lines.every((line) => line.length <= 32), isTrue);
  });
}
