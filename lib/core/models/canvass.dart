import '../utils/json_utils.dart';
import 'billing.dart';

class CanvassDeposit {
  const CanvassDeposit({
    this.depositDate,
    this.modeOfPayment,
    this.amount = 0,
    this.referenceNo,
    this.paymentEntry,
  });

  final DateTime? depositDate;
  final String? modeOfPayment;
  final double amount;
  final String? referenceNo;
  final String? paymentEntry;

  factory CanvassDeposit.fromJson(Map<String, dynamic> json) => CanvassDeposit(
        depositDate: asDateTime(json['deposit_date']),
        modeOfPayment: asString(json['mode_of_payment']),
        amount: asDouble(json['amount']) ?? 0,
        referenceNo: asString(json['reference_no']),
        paymentEntry: asString(json['payment_entry']),
      );

  Map<String, dynamic> toJson() => {
        'deposit_date': depositDate?.toIso8601String().split('T').first,
        'mode_of_payment': modeOfPayment,
        'amount': amount,
        'reference_no': referenceNo,
        'payment_entry': paymentEntry,
      };
}

class CanvassStockEntryItem {
  const CanvassStockEntryItem({
    required this.itemCode,
    this.itemName,
    this.qty = 0,
    this.uom,
    this.sWarehouse,
    this.tWarehouse,
    this.basicRate = 0,
  });

  final String itemCode;
  final String? itemName;
  final double qty;
  final String? uom;
  final String? sWarehouse;
  final String? tWarehouse;
  final double basicRate;

  factory CanvassStockEntryItem.fromJson(Map<String, dynamic> json) => CanvassStockEntryItem(
        itemCode: asString(json['item_code']) ?? '',
        itemName: asString(json['item_name']),
        qty: asDouble(json['qty']) ?? 0,
        uom: asString(json['uom']),
        sWarehouse: asString(json['s_warehouse']),
        tWarehouse: asString(json['t_warehouse']),
        basicRate: asDouble(json['basic_rate']) ?? 0,
      );
}

class CanvassStockEntry {
  const CanvassStockEntry({
    required this.name,
    this.uuid,
    this.purpose,
    this.stockEntryType,
    this.fromWarehouse,
    this.toWarehouse,
    this.postingDate,
    this.docstatus = 0,
    this.totalQty = 0,
    this.totalAmount = 0,
    this.items = const [],
  });

  final String name;
  final String? uuid;
  final String? purpose;
  final String? stockEntryType;
  final String? fromWarehouse;
  final String? toWarehouse;
  final DateTime? postingDate;
  final int docstatus;
  final double totalQty;
  final double totalAmount;
  final List<CanvassStockEntryItem> items;

  factory CanvassStockEntry.fromJson(Map<String, dynamic> json) => CanvassStockEntry(
        name: asString(json['name']) ?? '',
        uuid: asString(json['custom_sfa_uuid']),
        purpose: asString(json['canvass_purpose']) ??
            asString(json['custom_sfa_purpose']) ??
            _canvassStockPurpose(json['stock_entry_type']),
        stockEntryType: asString(json['stock_entry_type']),
        fromWarehouse: asString(json['from_warehouse']),
        toWarehouse: asString(json['to_warehouse']),
        postingDate: asDateTime(json['posting_date']),
        docstatus: asInt(json['docstatus']) ?? 0,
        totalQty: asDouble(json['total_qty']) ?? 0,
        totalAmount: asDouble(json['total_amount']) ?? 0,
        items: asList(json['items'])
            .map((e) => CanvassStockEntryItem.fromJson(asMap(e)))
            .toList(),
      );
}

class CanvassPaymentBrief {
  const CanvassPaymentBrief({
    required this.name,
    this.uuid,
    this.partyName,
    this.modeOfPayment,
    this.postingDate,
    this.receivedAmount = 0,
    this.status,
    this.docstatus = 0,
    this.allocatedAmount = 0,
  });

  final String name;
  final String? uuid;
  final String? partyName;
  final String? modeOfPayment;
  final DateTime? postingDate;
  final double receivedAmount;
  final String? status;
  final int docstatus;
  final double allocatedAmount;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;

  factory CanvassPaymentBrief.fromJson(Map<String, dynamic> json) => CanvassPaymentBrief(
        name: asString(json['name']) ?? '',
        uuid: asString(json['custom_sfa_uuid']),
        partyName: asString(json['party_name']) ?? asString(json['party']),
        modeOfPayment: asString(json['mode_of_payment']),
        postingDate: asDateTime(json['posting_date']),
        receivedAmount: asDouble(json['received_amount']) ?? 0,
        status: asString(json['status']),
        docstatus: asInt(json['docstatus']) ?? 0,
        allocatedAmount: asDouble(json['allocated_amount']) ?? 0,
      );
}

class CanvassInvoiceItem {
  const CanvassInvoiceItem({
    required this.itemCode,
    this.itemName,
    this.description,
    this.qty = 0,
    this.uom,
    this.stockUom,
    this.conversionFactor = 1,
    this.rate = 0,
    this.priceListRate = 0,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    this.amount = 0,
    this.netAmount,
    this.warehouse,
    this.incomeAccount,
    this.costCenter,
    this.isFreeItem = false,
  });

  final String itemCode;
  final String? itemName;
  final String? description;
  final double qty;
  final String? uom;
  final String? stockUom;
  final double conversionFactor;
  final double rate;
  final double priceListRate;
  final double discountPercentage;
  final double discountAmount;
  final double amount;
  final double? netAmount;
  final String? warehouse;
  final String? incomeAccount;
  final String? costCenter;
  final bool isFreeItem;

  factory CanvassInvoiceItem.fromJson(Map<String, dynamic> json) => CanvassInvoiceItem(
        itemCode: asString(json['item_code']) ?? '',
        itemName: asString(json['item_name']),
        description: asString(json['description']),
        qty: asDouble(json['qty']) ?? 0,
        uom: asString(json['uom']),
        stockUom: asString(json['stock_uom']),
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
        rate: asDouble(json['rate']) ?? 0,
        priceListRate: asDouble(json['price_list_rate']) ?? 0,
        discountPercentage: asDouble(json['discount_percentage']) ?? 0,
        discountAmount: asDouble(json['discount_amount']) ?? 0,
        amount: asDouble(json['amount']) ?? 0,
        netAmount: asDouble(json['net_amount']),
        warehouse: asString(json['warehouse']),
        incomeAccount: asString(json['income_account']),
        costCenter: asString(json['cost_center']),
        isFreeItem: asBool(json['is_free_item']),
      );

  Map<String, dynamic> toJson() => {
        'item_code': itemCode,
        'item_name': itemName,
        'description': description,
        'qty': qty,
        'uom': uom,
        'stock_uom': stockUom,
        'conversion_factor': conversionFactor,
        'rate': rate,
        'price_list_rate': priceListRate,
        'discount_percentage': discountPercentage,
        'discount_amount': discountAmount,
        'amount': amount,
        'net_amount': netAmount,
        'warehouse': warehouse,
        'income_account': incomeAccount,
        'cost_center': costCenter,
        'is_free_item': isFreeItem ? 1 : 0,
      };
}

class CanvassInvoice {
  const CanvassInvoice({
    required this.name,
    this.uuid,
    this.customer,
    this.customerName,
    this.postingDate,
    this.dueDate,
    this.status,
    this.workflowState,
    this.docstatus = 0,
    this.isReturn = false,
    this.returnAgainst,
    this.currency,
    this.netTotal = 0,
    this.totalTaxesAndCharges = 0,
    this.grandTotal = 0,
    this.roundedTotal,
    this.outstandingAmount = 0,
    this.pendingConfirmationAmount = 0,
    this.availableAmount = 0,
    this.paymentType = 'Credit',
    this.creditFlag = false,
    this.splitInvoiceFlag = false,
    this.splitInvoiceTotal = 0,
    this.splitInvoiceCount = 0,
    this.requiresEscalation = false,
    this.escalationReason,
    this.paidAmount = 0,
    this.updateStock = false,
    this.setWarehouse,
    this.session,
    this.salesPerson,
    this.storeVisit,
    this.creation,
    this.items = const [],
    this.payments = const [],
  });

  final String name;
  final String? uuid;
  final String? customer;
  final String? customerName;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final String? status;
  final String? workflowState;
  final int docstatus;
  final bool isReturn;
  final String? returnAgainst;
  final String? currency;
  final double netTotal;
  final double totalTaxesAndCharges;
  final double grandTotal;
  final double? roundedTotal;
  final double outstandingAmount;
  final double pendingConfirmationAmount;
  final double availableAmount;
  final String paymentType;
  final bool creditFlag;
  final bool splitInvoiceFlag;
  final double splitInvoiceTotal;
  final int splitInvoiceCount;
  final bool requiresEscalation;
  final String? escalationReason;
  final double paidAmount;
  final bool updateStock;
  final String? setWarehouse;
  final String? session;
  final String? salesPerson;
  final String? storeVisit;
  final DateTime? creation;
  final List<CanvassInvoiceItem> items;
  final List<CanvassPaymentBrief> payments;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isPendingReturn =>
      isReturn &&
      docstatus == 0 &&
      workflowState != null &&
      workflowState != 'Ditolak';

  double get availableToPay {
    if (availableAmount > 0 || outstandingAmount <= 0) return availableAmount;
    final computed = outstandingAmount - pendingConfirmationAmount;
    return computed < 0 ? 0 : computed;
  }

  factory CanvassInvoice.fromJson(Map<String, dynamic> json) {
    final outstanding = asDouble(json['outstanding_amount']) ?? 0;
    final pending = asDouble(json['pending_confirmation_amount']) ?? 0;
    final availableRaw = asDouble(json['available_amount']);
    return CanvassInvoice(
      name: asString(json['name']) ?? '',
      uuid: asString(json['custom_sfa_uuid']),
      customer: asString(json['customer']),
      customerName: asString(json['customer_name']),
      postingDate: asDateTime(json['posting_date']),
      dueDate: asDateTime(json['due_date']),
      status: asString(json['status']),
      workflowState: asString(json['workflow_state']),
      docstatus: asInt(json['docstatus']) ?? 0,
      isReturn: asBool(json['is_return']),
      returnAgainst: asString(json['return_against']),
      currency: asString(json['currency']),
      netTotal: asDouble(json['net_total']) ?? 0,
      totalTaxesAndCharges: asDouble(json['total_taxes_and_charges']) ?? 0,
      grandTotal: asDouble(json['grand_total']) ?? 0,
      roundedTotal: asDouble(json['rounded_total']),
      outstandingAmount: outstanding,
      pendingConfirmationAmount: pending,
      availableAmount: availableRaw ?? (outstanding - pending < 0 ? 0 : outstanding - pending),
      paymentType: asString(json['custom_sfa_canvass_payment_type']) ?? 'Credit',
      creditFlag: asBool(json['custom_sfa_credit_flag']),
      splitInvoiceFlag: asBool(json['custom_sfa_split_invoice_flag']),
      splitInvoiceTotal: asDouble(json['custom_sfa_split_invoice_total']) ?? 0,
      splitInvoiceCount: asInt(json['custom_sfa_split_invoice_count']) ?? 0,
      requiresEscalation: asBool(json['custom_sfa_requires_escalation']),
      escalationReason: asString(json['custom_sfa_escalation_reason']),
      paidAmount: asDouble(json['paid_amount']) ?? 0,
      updateStock: asBool(json['update_stock']),
      setWarehouse: asString(json['set_warehouse']),
      session: asString(json['custom_sfa_canvass_session']),
      salesPerson: asString(json['sales_person'] ?? json['custom_sfa_sales_person']),
      storeVisit: asString(json['custom_sfa_store_visit']),
      creation: asDateTime(json['creation']),
      items: asList(json['items']).map((e) => CanvassInvoiceItem.fromJson(asMap(e))).toList(),
      payments: asList(json['payments'])
          .map((e) => CanvassPaymentBrief.fromJson(asMap(e)))
          .toList(),
    );
  }
}

class CanvassSession {
  const CanvassSession({
    required this.name,
    this.uuid,
    this.sessionDate,
    this.salesPerson,
    this.salesPersonName,
    this.employee,
    this.employeeName,
    this.user,
    this.company,
    this.vehicleWarehouse,
    this.vehicleWarehouseName,
    this.status = 'Open',
    this.openedAt,
    this.closedAt,
    this.openingCash = 0,
    this.totalInvoiced = 0,
    this.totalCollected = 0,
    this.totalReturns = 0,
    this.cashCollected = 0,
    this.cashExpected = 0,
    this.depositedAmount = 0,
    this.varianceAmount = 0,
    this.invoiceCount = 0,
    this.returnCount = 0,
    this.paymentCount = 0,
    this.loadStockEntry,
    this.returnStockEntry,
    this.reconciledBy,
    this.reconciledAt,
    this.notes,
    this.reconcileNotes,
    this.deposits = const [],
    this.stockEntries = const [],
    this.invoices = const [],
    this.returns = const [],
    this.pendingReturns = const [],
    this.payments = const [],
  });

  final String name;
  final String? uuid;
  final DateTime? sessionDate;
  final String? salesPerson;
  final String? salesPersonName;
  final String? employee;
  final String? employeeName;
  final String? user;
  final String? company;
  final String? vehicleWarehouse;
  final String? vehicleWarehouseName;
  final String status;
  final DateTime? openedAt;
  final DateTime? closedAt;
  final double openingCash;
  final double totalInvoiced;
  final double totalCollected;
  final double totalReturns;
  final double cashCollected;
  final double cashExpected;
  final double depositedAmount;
  final double varianceAmount;
  final int invoiceCount;
  final int returnCount;
  final int paymentCount;
  final String? loadStockEntry;
  final String? returnStockEntry;
  final String? reconciledBy;
  final DateTime? reconciledAt;
  final String? notes;
  final String? reconcileNotes;
  final List<CanvassDeposit> deposits;
  final List<CanvassStockEntry> stockEntries;
  final List<CanvassInvoice> invoices;
  final List<CanvassInvoice> returns;
  final List<CanvassInvoice> pendingReturns;
  final List<CanvassPaymentBrief> payments;

  bool get isOpen => status == 'Open';
  bool get isClosed => status == 'Closed';
  bool get isReconciled => status == 'Reconciled';

  factory CanvassSession.fromJson(Map<String, dynamic> json) => CanvassSession(
        name: asString(json['name']) ?? '',
        uuid: asString(json['uuid']),
        sessionDate: asDateTime(json['session_date']),
        salesPerson: asString(json['sales_person']),
        salesPersonName: asString(json['sales_person_name']),
        employee: asString(json['employee']),
        employeeName: asString(json['employee_name']),
        user: asString(json['user']),
        company: asString(json['company']),
        vehicleWarehouse: asString(json['vehicle_warehouse']),
        vehicleWarehouseName: asString(json['vehicle_warehouse_name']),
        status: asString(json['status']) ?? 'Open',
        openedAt: asDateTime(json['opened_at']),
        closedAt: asDateTime(json['closed_at']),
        openingCash: asDouble(json['opening_cash']) ?? 0,
        totalInvoiced: asDouble(json['total_invoiced']) ?? 0,
        totalCollected: asDouble(json['total_collected']) ?? 0,
        totalReturns: asDouble(json['total_returns']) ?? 0,
        cashCollected: asDouble(json['cash_collected']) ?? 0,
        cashExpected: asDouble(json['cash_expected']) ?? 0,
        depositedAmount: asDouble(json['deposited_amount']) ?? 0,
        varianceAmount: asDouble(json['variance_amount']) ?? 0,
        invoiceCount: asInt(json['invoice_count']) ?? 0,
        returnCount: asInt(json['return_count']) ?? 0,
        paymentCount: asInt(json['payment_count']) ?? 0,
        loadStockEntry: asString(json['load_stock_entry']),
        returnStockEntry: asString(json['return_stock_entry']),
        reconciledBy: asString(json['reconciled_by']),
        reconciledAt: asDateTime(json['reconciled_at']),
        notes: asString(json['notes']),
        reconcileNotes: asString(json['reconcile_notes']),
        deposits: asList(json['deposits']).map((e) => CanvassDeposit.fromJson(asMap(e))).toList(),
        stockEntries: asList(json['stock_entries'])
            .map((e) => CanvassStockEntry.fromJson(asMap(e)))
            .toList(),
        invoices: asList(json['invoices']).map((e) => CanvassInvoice.fromJson(asMap(e))).toList(),
        returns: asList(json['returns']).map((e) => CanvassInvoice.fromJson(asMap(e))).toList(),
        pendingReturns: asList(json['pending_returns'])
            .map((e) => CanvassInvoice.fromJson(asMap(e)))
            .toList(),
        payments: asList(json['payments'])
            .map((e) => CanvassPaymentBrief.fromJson(asMap(e)))
            .toList(),
      );
}

class CanvassInvoiceMutationResult {
  const CanvassInvoiceMutationResult({
    required this.status,
    this.invoice,
    this.message,
    this.conflict = false,
  });

  final String status;
  final CanvassInvoice? invoice;
  final String? message;
  final bool conflict;

  bool get isSuccess => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict' || conflict;
  bool get isReview => status == 'review';
}

class CanvassPaymentMutationResult {
  const CanvassPaymentMutationResult({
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
  bool get isReview => status == 'review';
}

class CanvassSessionMutationResult {
  const CanvassSessionMutationResult({
    required this.status,
    this.session,
    this.message,
    this.conflict = false,
  });

  final String status;
  final CanvassSession? session;
  final String? message;
  final bool conflict;

  bool get isSuccess => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict' || conflict;
}

class CanvassStockMutationResult {
  const CanvassStockMutationResult({
    required this.status,
    this.stockEntry,
    this.session,
    this.message,
    this.conflict = false,
  });

  final String status;
  final CanvassStockEntry? stockEntry;
  final CanvassSession? session;
  final String? message;
  final bool conflict;

  bool get isSuccess => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict' || conflict;
}

class CanvassVehicleWarehouse {
  const CanvassVehicleWarehouse({
    required this.name,
    this.warehouseName,
    this.company,
    this.isVehicle = false,
  });

  final String name;
  final String? warehouseName;
  final String? company;
  final bool isVehicle;

  factory CanvassVehicleWarehouse.fromJson(Map<String, dynamic> json) =>
      CanvassVehicleWarehouse(
        name: asString(json['name']) ?? '',
        warehouseName: asString(json['warehouse_name']) ?? asString(json['name']),
        company: asString(json['company']),
        isVehicle: asBool(json['is_vehicle']) ||
            asString(json['warehouse_type']) == 'Vehicle' ||
            asBool(json['custom_sfa_is_vehicle_warehouse']),
      );
}

class CanvassWarehouses {
  const CanvassWarehouses({this.warehouses = const [], this.vehicleWarehouses = const []});

  final List<CanvassVehicleWarehouse> warehouses;
  final List<CanvassVehicleWarehouse> vehicleWarehouses;

  factory CanvassWarehouses.fromJson(Map<String, dynamic> json) => CanvassWarehouses(
        warehouses: asList(json['warehouses'])
            .map((e) => CanvassVehicleWarehouse.fromJson(asMap(e)))
            .toList(),
        vehicleWarehouses: asList(json['vehicle_warehouses'])
            .map((e) => CanvassVehicleWarehouse.fromJson(asMap(e)))
            .toList(),
      );
}

class CanvassVehicleStockItem {
  const CanvassVehicleStockItem({
    required this.itemCode,
    this.itemName,
    this.uom,
    this.warehouse,
    this.actualQty = 0,
    this.reservedQty = 0,
    this.availableQty = 0,
    this.valuationRate = 0,
  });

  final String itemCode;
  final String? itemName;
  final String? uom;
  final String? warehouse;
  final double actualQty;
  final double reservedQty;
  final double availableQty;
  final double valuationRate;

  factory CanvassVehicleStockItem.fromJson(Map<String, dynamic> json) =>
      CanvassVehicleStockItem(
        itemCode: asString(json['item_code']) ?? '',
        itemName: asString(json['item_name']),
        uom: asString(json['uom']),
        warehouse: asString(json['warehouse']),
        actualQty: asDouble(json['actual_qty']) ?? 0,
        reservedQty: asDouble(json['reserved_qty']) ?? 0,
        availableQty: asDouble(json['available_qty']) ?? 0,
        valuationRate: asDouble(json['valuation_rate']) ?? 0,
      );
}

class CanvassStockResult {
  const CanvassStockResult({this.warehouse, this.items = const []});

  final String? warehouse;
  final List<CanvassVehicleStockItem> items;

  factory CanvassStockResult.fromJson(Map<String, dynamic> json) => CanvassStockResult(
        warehouse: asString(json['warehouse']),
        items: asList(json['items'])
            .map((e) => CanvassVehicleStockItem.fromJson(asMap(e)))
            .toList(),
      );
}

class CanvassHistory {
  const CanvassHistory({this.sessions = const [], this.invoices = const []});

  final List<CanvassSession> sessions;
  final List<CanvassInvoice> invoices;

  factory CanvassHistory.fromJson(Map<String, dynamic> json) => CanvassHistory(
        sessions:
            asList(json['sessions']).map((e) => CanvassSession.fromJson(asMap(e))).toList(),
        invoices:
            asList(json['invoices']).map((e) => CanvassInvoice.fromJson(asMap(e))).toList(),
      );
}

String? _canvassStockPurpose(Object? stockEntryType) {
  switch (stockEntryType) {
    case 'SFA Canvass Load':
      return 'Load';
    case 'SFA Canvass Return':
      return 'Return';
    default:
      return null;
  }
}
