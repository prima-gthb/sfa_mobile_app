import '../utils/json_utils.dart';

class OutletOrderHistory {
  const OutletOrderHistory({
    required this.name,
    this.customer,
    this.customerName,
    this.transactionDate,
    this.deliveryDate,
    this.status,
    this.workflowState,
    this.docstatus = 0,
    this.currency,
    this.grandTotal = 0,
    this.roundedTotal,
    this.salesPerson,
    this.storeVisit,
  });

  final String name;
  final String? customer;
  final String? customerName;
  final DateTime? transactionDate;
  final DateTime? deliveryDate;
  final String? status;
  final String? workflowState;
  final int docstatus;
  final String? currency;
  final double grandTotal;
  final double? roundedTotal;
  final String? salesPerson;
  final String? storeVisit;

  bool get isDraft => docstatus == 0;
  bool get isClosed => (status ?? '').toLowerCase() == 'closed';
  double get displayTotal =>
      roundedTotal != null && roundedTotal! > 0 ? roundedTotal! : grandTotal;

  factory OutletOrderHistory.fromJson(Map<String, dynamic> json) =>
      OutletOrderHistory(
        name: asString(json['name']) ?? '',
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        transactionDate: asDateTime(json['transaction_date']),
        deliveryDate: asDateTime(json['delivery_date']),
        status: asString(json['status']),
        workflowState: asString(json['workflow_state']),
        docstatus: asInt(json['docstatus']) ?? 0,
        currency: asString(json['currency']),
        grandTotal: asDouble(json['grand_total']) ?? 0,
        roundedTotal: asDouble(json['rounded_total']),
        salesPerson: asString(json['sales_person'] ?? json['custom_sfa_sales_person']),
        storeVisit: asString(json['custom_sfa_store_visit']),
      );
}

class OutletInvoiceHistory {
  const OutletInvoiceHistory({
    required this.name,
    this.customer,
    this.customerName,
    this.postingDate,
    this.dueDate,
    this.status,
    this.docstatus = 0,
    this.currency,
    this.grandTotal = 0,
    this.roundedTotal,
    this.outstandingAmount = 0,
    this.paidAmount = 0,
    this.isReturn = false,
    this.returnAgainst,
    this.salesPerson,
    this.storeVisit,
  });

  final String name;
  final String? customer;
  final String? customerName;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final String? status;
  final int docstatus;
  final String? currency;
  final double grandTotal;
  final double? roundedTotal;
  final double outstandingAmount;
  final double paidAmount;
  final bool isReturn;
  final String? returnAgainst;
  final String? salesPerson;
  final String? storeVisit;

  bool get isDraft => docstatus == 0;
  bool get isPaid =>
      !isReturn &&
      (docstatus == 1 || docstatus == 0) &&
      outstandingAmount <= 0 &&
      grandTotal >= 0;
  bool get isOverdue {
    final due = dueDate;
    if (due == null || isReturn || isDraft || outstandingAmount <= 0) {
      return false;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  bool get isUnpaid => !isReturn && !isDraft && outstandingAmount > 0;

  double get displayTotal =>
      roundedTotal != null && roundedTotal! > 0 ? roundedTotal! : grandTotal;

  factory OutletInvoiceHistory.fromJson(Map<String, dynamic> json) =>
      OutletInvoiceHistory(
        name: asString(json['name']) ?? '',
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        postingDate: asDateTime(json['posting_date']),
        dueDate: asDateTime(json['due_date']),
        status: asString(json['status']),
        docstatus: asInt(json['docstatus']) ?? 0,
        currency: asString(json['currency']),
        grandTotal: asDouble(json['grand_total']) ?? 0,
        roundedTotal: asDouble(json['rounded_total']),
        outstandingAmount: asDouble(json['outstanding_amount']) ?? 0,
        paidAmount: asDouble(json['paid_amount']) ?? 0,
        isReturn: asBool(json['is_return']),
        returnAgainst: asString(json['return_against']),
        salesPerson: asString(json['sales_person'] ?? json['custom_sfa_sales_person']),
        storeVisit: asString(json['custom_sfa_store_visit']),
      );
}

class OutletHistory {
  const OutletHistory({
    required this.customer,
    this.orders = const [],
    this.invoices = const [],
  });

  final String customer;
  final List<OutletOrderHistory> orders;
  final List<OutletInvoiceHistory> invoices;

  factory OutletHistory.fromJson(Map<String, dynamic> json) => OutletHistory(
        customer: asString(json['customer']) ?? '',
        orders: asList(json['orders'])
            .map((e) => OutletOrderHistory.fromJson(asMap(e)))
            .where((e) => e.name.isNotEmpty)
            .toList(),
        invoices: asList(json['invoices'])
            .map((e) => OutletInvoiceHistory.fromJson(asMap(e)))
            .where((e) => e.name.isNotEmpty)
            .toList(),
      );
}
