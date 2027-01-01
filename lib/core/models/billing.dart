import '../utils/json_utils.dart';

class OutstandingInvoice {
  const OutstandingInvoice({
    required this.name,
    required this.customer,
    this.customerName,
    this.company,
    this.territory,
    this.postingDate,
    this.dueDate,
    this.grandTotal = 0,
    this.outstandingAmount = 0,
    this.pendingConfirmationAmount = 0,
    this.availableAmount = 0,
    this.currency,
    this.status,
    this.isReturn = false,
    this.isOverdue = false,
    this.daysOverdue = 0,
    this.salesPerson,
    this.storeVisit,
  });

  final String name;
  final String customer;
  final String? customerName;
  final String? company;
  final String? territory;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final double grandTotal;
  final double outstandingAmount;
  final double pendingConfirmationAmount;
  final double availableAmount;
  final String? currency;
  final String? status;
  final bool isReturn;
  final bool isOverdue;
  final int daysOverdue;
  final String? salesPerson;
  final String? storeVisit;

  double get availableToPay {
    if (availableAmount > 0 || outstandingAmount <= 0) return availableAmount;
    final computed = outstandingAmount - pendingConfirmationAmount;
    return computed < 0 ? 0 : computed;
  }

  factory OutstandingInvoice.fromJson(Map<String, dynamic> json) {
    final outstanding = asDouble(json['outstanding_amount']) ?? 0;
    final pending = asDouble(json['pending_confirmation_amount']) ?? 0;
    final availableRaw = asDouble(json['available_amount']);
    return OutstandingInvoice(
      name: asString(json['name']) ?? '',
      customer: asString(json['customer']) ?? '',
      customerName: asString(json['customer_name']),
      company: asString(json['company']),
      territory: asString(json['territory']),
      postingDate: asDateTime(json['posting_date']),
      dueDate: asDateTime(json['due_date']),
      grandTotal: asDouble(json['grand_total']) ?? 0,
      outstandingAmount: outstanding,
      pendingConfirmationAmount: pending,
      availableAmount: availableRaw ?? (outstanding - pending < 0 ? 0 : outstanding - pending),
      currency: asString(json['currency']),
      status: asString(json['status']),
      isReturn: asBool(json['is_return']),
      isOverdue: asBool(json['is_overdue']),
      daysOverdue: asInt(json['days_overdue']) ?? 0,
      salesPerson: asString(json['sales_person']),
      storeVisit: asString(json['store_visit']),
    );
  }
}

class BillingSummary {
  const BillingSummary({
    this.count = 0,
    this.totalOutstanding = 0,
    this.overdueCount = 0,
    this.overdueOutstanding = 0,
    this.asOfDate,
  });

  final int count;
  final double totalOutstanding;
  final int overdueCount;
  final double overdueOutstanding;
  final DateTime? asOfDate;

  factory BillingSummary.fromJson(Map<String, dynamic> json) => BillingSummary(
        count: asInt(json['count']) ?? 0,
        totalOutstanding: asDouble(json['total_outstanding']) ?? 0,
        overdueCount: asInt(json['overdue_count']) ?? 0,
        overdueOutstanding: asDouble(json['overdue_outstanding']) ?? 0,
        asOfDate: asDateTime(json['as_of_date']),
      );
}

class BillingOutstandingResult {
  const BillingOutstandingResult({
    this.invoices = const [],
    this.summary = const BillingSummary(),
    this.serverTime,
  });

  final List<OutstandingInvoice> invoices;
  final BillingSummary summary;
  final DateTime? serverTime;

  factory BillingOutstandingResult.fromJson(Map<String, dynamic> json) => BillingOutstandingResult(
        invoices: asList(json['invoices'])
            .map((e) => OutstandingInvoice.fromJson(asMap(e)))
            .toList(),
        summary: BillingSummary.fromJson(asMap(json['summary'])),
        serverTime: asDateTime(json['server_time']),
      );
}

class PaymentMode {
  const PaymentMode({
    required this.modeOfPayment,
    this.type,
    this.defaultAccount,
    this.configured = false,
  });

  final String modeOfPayment;
  final String? type;
  final String? defaultAccount;
  final bool configured;

  bool get isCash => (type ?? '').toLowerCase() == 'cash';

  factory PaymentMode.fromJson(Map<String, dynamic> json) => PaymentMode(
        modeOfPayment: asString(json['mode_of_payment']) ?? '',
        type: asString(json['type']),
        defaultAccount: asString(json['default_account']),
        configured: asBool(json['configured']),
      );
}

class PaymentEntryReference {
  const PaymentEntryReference({
    this.referenceDoctype = 'Sales Invoice',
    required this.referenceName,
    this.dueDate,
    this.totalAmount = 0,
    this.outstandingAmount = 0,
    this.allocatedAmount = 0,
    this.exchangeRate = 1,
    this.paymentTerm,
  });

  final String referenceDoctype;
  final String referenceName;
  final DateTime? dueDate;
  final double totalAmount;
  final double outstandingAmount;
  final double allocatedAmount;
  final double exchangeRate;
  final String? paymentTerm;

  factory PaymentEntryReference.fromJson(Map<String, dynamic> json) => PaymentEntryReference(
        referenceDoctype: asString(json['reference_doctype']) ?? 'Sales Invoice',
        referenceName: asString(json['reference_name']) ?? '',
        dueDate: asDateTime(json['due_date']),
        totalAmount: asDouble(json['total_amount']) ?? 0,
        outstandingAmount: asDouble(json['outstanding_amount']) ?? 0,
        allocatedAmount: asDouble(json['allocated_amount']) ?? 0,
        exchangeRate: asDouble(json['exchange_rate']) ?? 1,
        paymentTerm: asString(json['payment_term']),
      );

  Map<String, dynamic> toJson() => {
        'reference_doctype': referenceDoctype,
        'reference_name': referenceName,
        'due_date': dueDate?.toIso8601String().split('T').first,
        'total_amount': totalAmount,
        'outstanding_amount': outstandingAmount,
        'allocated_amount': allocatedAmount,
        'exchange_rate': exchangeRate,
      };
}

class PaymentEntryDraft {
  const PaymentEntryDraft({
    required this.name,
    this.uuid,
    this.storeVisit,
    this.salesPerson,
    required this.customer,
    this.customerName,
    this.company,
    this.postingDate,
    this.modeOfPayment,
    this.paidFrom,
    this.paidTo,
    this.paidAmount = 0,
    this.receivedAmount = 0,
    this.receiptNo,
    this.referenceNo,
    this.referenceDate,
    this.remarks,
    this.status,
    this.docstatus = 0,
    this.owner,
    this.creation,
    this.modified,
    this.references = const [],
  });

  final String name;
  final String? uuid;
  final String? storeVisit;
  final String? salesPerson;
  final String customer;
  final String? customerName;
  final String? company;
  final DateTime? postingDate;
  final String? modeOfPayment;
  final String? paidFrom;
  final String? paidTo;
  final double paidAmount;
  final double receivedAmount;
  final String? receiptNo;
  final String? referenceNo;
  final DateTime? referenceDate;
  final String? remarks;
  final String? status;
  final int docstatus;
  final String? owner;
  final DateTime? creation;
  final DateTime? modified;
  final List<PaymentEntryReference> references;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;

  factory PaymentEntryDraft.fromJson(Map<String, dynamic> json) => PaymentEntryDraft(
        name: asString(json['name']) ?? '',
        uuid: asString(json['custom_sfa_uuid']),
        storeVisit: asString(json['custom_sfa_store_visit']),
        salesPerson: asString(json['custom_sfa_sales_person'] ?? json['sales_person']),
        customer: asString(json['party']) ?? asString(json['customer']) ?? '',
        customerName: asString(json['party_name']) ?? asString(json['customer_name']),
        company: asString(json['company']),
        postingDate: asDateTime(json['posting_date']),
        modeOfPayment: asString(json['mode_of_payment']),
        paidFrom: asString(json['paid_from']),
        paidTo: asString(json['paid_to']),
        paidAmount: asDouble(json['paid_amount']) ?? 0,
        receivedAmount: asDouble(json['received_amount']) ?? 0,
        receiptNo: asString(json['custom_sfa_receipt_no']),
        referenceNo: asString(json['reference_no']),
        referenceDate: asDateTime(json['reference_date']),
        remarks: asString(json['remarks']),
        status: asString(json['status']),
        docstatus: asInt(json['docstatus']) ?? 0,
        owner: asString(json['owner']),
        creation: asDateTime(json['creation']),
        modified: asDateTime(json['modified']),
        references: asList(json['references'])
            .map((e) => PaymentEntryReference.fromJson(asMap(e)))
            .toList(),
      );
}

class PaymentMutationResult {
  const PaymentMutationResult({
    required this.status,
    this.payment,
    this.message,
    this.conflict = false,
  });

  final String status;
  final PaymentEntryDraft? payment;
  final String? message;
  final bool conflict;

  bool get isSuccess => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict' || conflict;
}

class PaymentDraftListResult {
  const PaymentDraftListResult({this.payments = const [], this.serverTime});

  final List<PaymentEntryDraft> payments;
  final DateTime? serverTime;

  factory PaymentDraftListResult.fromJson(Map<String, dynamic> json) => PaymentDraftListResult(
        payments: asList(json['payments'])
            .map((e) => PaymentEntryDraft.fromJson(asMap(e)))
            .toList(),
        serverTime: asDateTime(json['server_time']),
      );
}
