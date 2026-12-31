import '../models/billing.dart';
import '../models/canvass.dart';
import '../models/sales_order.dart';
import '../utils/format.dart';

class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.qty,
    this.uom,
    required this.rate,
    required this.amount,
    this.isFreeItem = false,
  });

  final String name;
  final double qty;
  final String? uom;
  final double rate;
  final double amount;
  final bool isFreeItem;
}

class ReceiptData {
  const ReceiptData({
    required this.title,
    required this.invoiceName,
    required this.dateText,
    required this.customerName,
    required this.customerId,
    this.salesPerson,
    this.session,
    this.returnAgainst,
    this.receiptNo,
    required this.items,
    required this.total,
    required this.paid,
    required this.outstanding,
    this.companyName,
    this.currency,
    this.footer = 'Terima kasih',
    this.notices = const [],
    this.showPayment = true,
    this.totalNote,
    this.totalLabel = 'Total',
    this.extraLines = const [],
  });

  final String title;
  final String invoiceName;
  final String dateText;
  final String customerName;
  final String customerId;
  final String? salesPerson;
  final String? session;
  final String? returnAgainst;
  final String? receiptNo;
  final List<ReceiptItem> items;
  final double total;
  final double paid;
  final double outstanding;
  final String? companyName;
  final String? currency;
  final String footer;
  final List<String> notices;
  final bool showPayment;
  final String? totalNote;
  final String totalLabel;
  final List<String> extraLines;

  String get moneyPrefix => (currency ?? '').trim();

  String money(num value) {
    final formatted = formatMoney(value);
    return moneyPrefix.isEmpty ? formatted : '$moneyPrefix $formatted';
  }

  factory ReceiptData.fromInvoice(CanvassInvoice invoice, {String? companyName}) {
    final items = invoice.items
        .map(
          (item) => ReceiptItem(
            name: item.itemName ?? item.itemCode,
            qty: item.qty,
            uom: item.uom,
            rate: item.rate,
            amount: item.amount,
            isFreeItem: item.isFreeItem,
          ),
        )
        .toList();
    return ReceiptData(
      title: invoice.isReturn ? 'NOTA RETUR' : 'NOTA PENJUALAN',
      invoiceName: invoice.name,
      dateText: formatDate(invoice.postingDate ?? invoice.creation),
      customerName: invoice.customerName ?? invoice.customer ?? '-',
      customerId: invoice.customer ?? '-',
      salesPerson: invoice.salesPerson,
      session: invoice.session,
      returnAgainst: invoice.returnAgainst,
      items: items,
      total: invoice.grandTotal,
      paid: invoice.paidAmount > 0
          ? invoice.paidAmount
          : (invoice.grandTotal - invoice.outstandingAmount).clamp(0, double.infinity),
      outstanding: invoice.outstandingAmount,
      companyName: companyName,
      currency: invoice.currency,
    );
  }

  factory ReceiptData.fromPayment(
    PaymentEntryDraft payment, {
    String? companyName,
  }) {
    final amount = payment.receivedAmount > 0
        ? payment.receivedAmount
        : payment.paidAmount;
    return ReceiptData(
      title: 'BUKTI PEMBAYARAN',
      invoiceName: payment.name,
      dateText: formatDate(payment.postingDate ?? payment.creation),
      customerName: payment.customerName ?? payment.customer,
      customerId: payment.customer,
      salesPerson: payment.salesPerson,
      receiptNo: payment.receiptNo,
      items: const [],
      total: amount,
      paid: amount,
      outstanding: 0,
      companyName: companyName,
      currency: 'IDR',
      notices: const ['PEMBAYARAN DITERIMA'],
      showPayment: false,
      totalLabel: 'Dibayar',
      extraLines: [
        if (payment.modeOfPayment != null) 'Mode: ${payment.modeOfPayment}',
        if (payment.referenceNo != null) 'Ref: ${payment.referenceNo}',
        'Status: ${payment.isSubmitted ? 'Terkonfirmasi' : 'Draft'}',
      ],
      footer: 'Simpan bukti ini',
    );
  }

  factory ReceiptData.fromSalesOrder(
    SalesOrder order, {
    String? companyName,
    bool isEstimate = false,
  }) {
    final items = order.items
        .map(
          (item) => ReceiptItem(
            name: item.itemName ?? item.itemCode,
            qty: item.qty,
            uom: item.uom,
            rate: item.rate,
            amount: item.amount,
            isFreeItem: item.isFreeItem,
          ),
        )
        .toList();
    final total = order.displayTotal > 0 ? order.displayTotal : order.grandTotal;
    return ReceiptData(
      title: 'BUKTI PESANAN',
      invoiceName: order.name,
      dateText: formatDate(order.transactionDate ?? order.creation),
      customerName: order.customerName ?? order.customer,
      customerId: order.customer,
      salesPerson: order.customSfaSalesPerson,
      items: items,
      total: total,
      paid: 0,
      outstanding: 0,
      companyName: companyName,
      currency: order.currency,
      notices: [
        'BUKAN FAKTUR',
        if (isEstimate) 'ESTIMASI',
      ],
      showPayment: false,
      totalNote: isEstimate && total <= 0 ? 'Total dihitung saat sinkron' : null,
      footer: isEstimate ? 'ESTIMASI - belum tersinkron' : 'Terima kasih',
    );
  }

  List<String> previewLines({int width = 32}) {
    final lines = <String>[];
    lines.add(_center(title, width));
    if (companyName != null && companyName!.trim().isNotEmpty) {
      lines.addAll(_wrap(companyName!, width).map((e) => _center(e, width)));
    }
    for (final notice in notices) {
      lines.addAll(_wrap(notice, width).map((e) => _center(e, width)));
    }
    lines.add('-' * width);
    lines.addAll(_wrap('No: $invoiceName', width));
    if (receiptNo != null && receiptNo!.isNotEmpty) {
      lines.addAll(_wrap('No. Bukti: $receiptNo', width));
    }
    lines.addAll(_wrap('Tgl: $dateText', width));
    lines.addAll(_wrap('Outlet: $customerName', width));
    lines.addAll(_wrap('Customer: $customerId', width));
    if (salesPerson != null && salesPerson!.isNotEmpty) {
      lines.addAll(_wrap('Sales: $salesPerson', width));
    }
    if (session != null && session!.isNotEmpty) {
      lines.addAll(_wrap('Sesi: $session', width));
    }
    if (returnAgainst != null && returnAgainst!.isNotEmpty) {
      lines.addAll(_wrap('Retur dari: $returnAgainst', width));
    }
    lines.add('-' * width);
    for (final extra in extraLines) {
      lines.addAll(_wrap(extra, width));
    }
    for (final item in items) {
      lines.addAll(_wrap(item.name, width));
      final qtyText = '${formatQty(item.qty)} ${item.uom ?? ''}'.trim();
      final left = item.isFreeItem
          ? '$qtyText x BONUS'
          : '$qtyText x ${money(item.rate)}';
      final amountText = item.isFreeItem ? '0' : money(item.amount);
      lines.add(_leftRight(left, amountText, width));
    }
    if (items.isNotEmpty) lines.add('-' * width);
    if (totalNote != null) {
      lines.addAll(_wrap(totalNote!, width).map((e) => _center(e, width)));
    } else {
      lines.add(_leftRight(totalLabel, money(total), width));
    }
    if (showPayment) {
      lines.add(_leftRight('Dibayar', money(paid), width));
      lines.add(_leftRight('Sisa', money(outstanding), width));
    }
    lines.add('-' * width);
    lines.add(_center(footer, width));
    return lines;
  }

  String previewText({int width = 32}) => previewLines(width: width).join('\n');

  static String _leftRight(String left, String right, int width) {
    var text = left;
    final room = width - right.length - 1;
    if (text.length > room) {
      text = room <= 0 ? '' : text.substring(0, room);
    }
    final pad = width - text.length - right.length;
    return '$text${' ' * (pad < 1 ? 1 : pad)}$right';
  }

  static String _center(String text, int width) {
    if (text.length >= width) return text.substring(0, width);
    final pad = (width - text.length) ~/ 2;
    return '${' ' * pad}$text';
  }

  static List<String> _wrap(String text, int width) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [''];
    if (trimmed.length <= width) return [trimmed];
    final result = <String>[];
    var remaining = trimmed;
    while (remaining.length > width) {
      var cut = remaining.lastIndexOf(' ', width);
      if (cut <= 0) cut = width;
      result.add(remaining.substring(0, cut).trimRight());
      remaining = remaining.substring(cut).trimLeft();
    }
    if (remaining.isNotEmpty) result.add(remaining);
    return result;
  }
}
