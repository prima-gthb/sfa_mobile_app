import '../utils/json_utils.dart';
import 'credit.dart';

class OrderWarning {
  const OrderWarning({
    required this.code,
    required this.message,
    this.type,
    this.itemCode,
    this.itemName,
    this.warehouse,
    this.requiredQty,
    this.availableQty,
    this.shortageQty,
    this.uom,
    this.creditLimit,
    this.outstanding,
    this.orderTotal,
    this.projectedOutstanding,
    this.exceedAmount,
    this.orderCount,
    this.combinedTotal,
  });

  final String code;
  final String message;
  final String? type;
  final String? itemCode;
  final String? itemName;
  final String? warehouse;
  final double? requiredQty;
  final double? availableQty;
  final double? shortageQty;
  final String? uom;
  final double? creditLimit;
  final double? outstanding;
  final double? orderTotal;
  final double? projectedOutstanding;
  final double? exceedAmount;
  final int? orderCount;
  final double? combinedTotal;

  bool get isStock => type == 'stock' || code == 'insufficient_stock';
  bool get isCredit =>
      type == 'credit' ||
      code == 'credit_limit_exceeded' ||
      code == 'overdue_invoice' ||
      code == 'split_invoice_detected';

  factory OrderWarning.fromJson(Map<String, dynamic> json) => OrderWarning(
        code: asString(json['code']) ?? 'warning',
        message: asString(json['message']) ?? '',
        type: asString(json['type']),
        itemCode: asString(json['item_code']),
        itemName: asString(json['item_name']),
        warehouse: asString(json['warehouse']),
        requiredQty: asDouble(json['required_qty']),
        availableQty: asDouble(json['available_qty']),
        shortageQty: asDouble(json['shortage_qty']),
        uom: asString(json['uom']),
        creditLimit: asDouble(json['credit_limit']),
        outstanding: asDouble(json['outstanding']),
        orderTotal: asDouble(json['order_total']),
        projectedOutstanding: asDouble(json['projected_outstanding']),
        exceedAmount: asDouble(json['exceed_amount']),
        orderCount: asInt(json['order_count']),
        combinedTotal: asDouble(json['combined_total']),
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'message': message,
        'type': type,
        'item_code': itemCode,
        'item_name': itemName,
        'warehouse': warehouse,
        'required_qty': requiredQty,
        'available_qty': availableQty,
        'shortage_qty': shortageQty,
        'uom': uom,
        'credit_limit': creditLimit,
        'outstanding': outstanding,
        'order_total': orderTotal,
        'projected_outstanding': projectedOutstanding,
        'exceed_amount': exceedAmount,
        'order_count': orderCount,
        'combined_total': combinedTotal,
      };
}

class SalesOrderItem {
  const SalesOrderItem({
    this.name,
    required this.itemCode,
    this.itemName,
    this.description,
    this.qty = 0,
    this.uom,
    this.stockUom,
    this.conversionFactor = 1,
    this.stockQty = 0,
    this.rate = 0,
    this.priceListRate = 0,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    this.amount = 0,
    this.netRate,
    this.netAmount,
    this.warehouse,
    this.deliveryDate,
    this.pricingRules,
    this.isFreeItem = false,
  });

  final String? name;
  final String itemCode;
  final String? itemName;
  final String? description;
  final double qty;
  final String? uom;
  final String? stockUom;
  final double conversionFactor;
  final double stockQty;
  final double rate;
  final double priceListRate;
  final double discountPercentage;
  final double discountAmount;
  final double amount;
  final double? netRate;
  final double? netAmount;
  final String? warehouse;
  final String? deliveryDate;
  final String? pricingRules;
  final bool isFreeItem;

  factory SalesOrderItem.fromJson(Map<String, dynamic> json) => SalesOrderItem(
        name: asString(json['name']),
        itemCode: asString(json['item_code']) ?? '',
        itemName: asString(json['item_name']),
        description: asString(json['description']),
        qty: asDouble(json['qty']) ?? 0,
        uom: asString(json['uom']),
        stockUom: asString(json['stock_uom']),
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
        stockQty: asDouble(json['stock_qty']) ?? 0,
        rate: asDouble(json['rate']) ?? 0,
        priceListRate: asDouble(json['price_list_rate']) ?? 0,
        discountPercentage: asDouble(json['discount_percentage']) ?? 0,
        discountAmount: asDouble(json['discount_amount']) ?? 0,
        amount: asDouble(json['amount']) ?? 0,
        netRate: asDouble(json['net_rate']),
        netAmount: asDouble(json['net_amount']),
        warehouse: asString(json['warehouse']),
        deliveryDate: asString(json['delivery_date']),
        pricingRules: asString(json['pricing_rules']),
        isFreeItem: asBool(json['is_free_item']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'item_code': itemCode,
        'item_name': itemName,
        'description': description,
        'qty': qty,
        'uom': uom,
        'stock_uom': stockUom,
        'conversion_factor': conversionFactor,
        'stock_qty': stockQty,
        'rate': rate,
        'price_list_rate': priceListRate,
        'discount_percentage': discountPercentage,
        'discount_amount': discountAmount,
        'amount': amount,
        'net_rate': netRate,
        'net_amount': netAmount,
        'warehouse': warehouse,
        'delivery_date': deliveryDate,
        'pricing_rules': pricingRules,
        'is_free_item': isFreeItem ? 1 : 0,
      };
}

class SalesOrder {
  const SalesOrder({
    required this.name,
    required this.customer,
    this.customerName,
    this.company,
    this.territory,
    this.transactionDate,
    this.deliveryDate,
    this.status,
    this.workflowState,
    this.docstatus = 0,
    this.currency,
    this.sellingPriceList,
    this.setWarehouse,
    this.totalQty = 0,
    this.netTotal = 0,
    this.totalTaxesAndCharges = 0,
    this.grandTotal = 0,
    this.roundedTotal,
    this.customSfaUuid,
    this.customSfaStoreVisit,
    this.salesPerson,
    this.customSfaClientCreatedAt,
    this.creditFlag = false,
    this.splitInvoiceFlag = false,
    this.splitInvoiceTotal = 0,
    this.splitInvoiceCount = 0,
    this.requiresEscalation = false,
    this.escalationReason,
    this.creation,
    this.modified,
    this.owner,
    this.items = const [],
  });

  final String name;
  final String customer;
  final String? customerName;
  final String? company;
  final String? territory;
  final DateTime? transactionDate;
  final DateTime? deliveryDate;
  final String? status;
  final String? workflowState;
  final int docstatus;
  final String? currency;
  final String? sellingPriceList;
  final String? setWarehouse;
  final double totalQty;
  final double netTotal;
  final double totalTaxesAndCharges;
  final double grandTotal;
  final double? roundedTotal;
  final String? customSfaUuid;
  final String? customSfaStoreVisit;
  final String? salesPerson;
  final DateTime? customSfaClientCreatedAt;
  final bool creditFlag;
  final bool splitInvoiceFlag;
  final double splitInvoiceTotal;
  final int splitInvoiceCount;
  final bool requiresEscalation;
  final String? escalationReason;
  final DateTime? creation;
  final DateTime? modified;
  final String? owner;
  final List<SalesOrderItem> items;

  bool get isDraft => docstatus == 0;
  bool get isSubmitted => docstatus == 1;
  bool get isClosed => (status ?? '').toLowerCase() == 'closed';
  double get displayTotal => roundedTotal != null && roundedTotal! > 0 ? roundedTotal! : grandTotal;

  factory SalesOrder.fromJson(Map<String, dynamic> json) => SalesOrder(
        name: asString(json['name']) ?? '',
        customer: asString(json['customer']) ?? '',
        customerName: asString(json['customer_name']),
        company: asString(json['company']),
        territory: asString(json['territory']),
        transactionDate: asDateTime(json['transaction_date']),
        deliveryDate: asDateTime(json['delivery_date']),
        status: asString(json['status']),
        workflowState: asString(json['workflow_state']),
        docstatus: asInt(json['docstatus']) ?? 0,
        currency: asString(json['currency']),
        sellingPriceList: asString(json['selling_price_list']),
        setWarehouse: asString(json['set_warehouse']),
        totalQty: asDouble(json['total_qty']) ?? 0,
        netTotal: asDouble(json['net_total']) ?? 0,
        totalTaxesAndCharges: asDouble(json['total_taxes_and_charges']) ?? 0,
        grandTotal: asDouble(json['grand_total']) ?? 0,
        roundedTotal: asDouble(json['rounded_total']),
        customSfaUuid: asString(json['custom_sfa_uuid']),
        customSfaStoreVisit: asString(json['custom_sfa_store_visit']),
        salesPerson: asString(json['sales_person'] ?? json['custom_sfa_sales_person']),
        customSfaClientCreatedAt: asDateTime(json['custom_sfa_client_created_at']),
        creditFlag: asBool(json['custom_sfa_credit_flag']),
        splitInvoiceFlag: asBool(json['custom_sfa_split_invoice_flag']),
        splitInvoiceTotal: asDouble(json['custom_sfa_split_invoice_total']) ?? 0,
        splitInvoiceCount: asInt(json['custom_sfa_split_invoice_count']) ?? 0,
        requiresEscalation: asBool(json['custom_sfa_requires_escalation']),
        escalationReason: asString(json['custom_sfa_escalation_reason']),
        creation: asDateTime(json['creation']),
        modified: asDateTime(json['modified']),
        owner: asString(json['owner']),
        items: asList(json['items'])
            .map((e) => SalesOrderItem.fromJson(asMap(e)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'customer': customer,
        'customer_name': customerName,
        'company': company,
        'territory': territory,
        'transaction_date': transactionDate?.toIso8601String(),
        'delivery_date': deliveryDate?.toIso8601String(),
        'status': status,
        'workflow_state': workflowState,
        'docstatus': docstatus,
        'currency': currency,
        'selling_price_list': sellingPriceList,
        'set_warehouse': setWarehouse,
        'total_qty': totalQty,
        'net_total': netTotal,
        'total_taxes_and_charges': totalTaxesAndCharges,
        'grand_total': grandTotal,
        'rounded_total': roundedTotal,
        'custom_sfa_uuid': customSfaUuid,
        'custom_sfa_store_visit': customSfaStoreVisit,
        'sales_person': salesPerson,
        'custom_sfa_client_created_at': customSfaClientCreatedAt?.toIso8601String(),
        'custom_sfa_credit_flag': creditFlag ? 1 : 0,
        'custom_sfa_split_invoice_flag': splitInvoiceFlag ? 1 : 0,
        'custom_sfa_split_invoice_total': splitInvoiceTotal,
        'custom_sfa_split_invoice_count': splitInvoiceCount,
        'custom_sfa_requires_escalation': requiresEscalation ? 1 : 0,
        'custom_sfa_escalation_reason': escalationReason,
        'creation': creation?.toIso8601String(),
        'modified': modified?.toIso8601String(),
        'owner': owner,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class OrderComment {
  const OrderComment({
    required this.name,
    required this.content,
    this.commentBy,
    this.commentEmail,
    this.creation,
  });

  final String name;
  final String content;
  final String? commentBy;
  final String? commentEmail;
  final DateTime? creation;

  factory OrderComment.fromJson(Map<String, dynamic> json) => OrderComment(
        name: asString(json['name']) ?? '',
        content: asString(json['content']) ?? '',
        commentBy: asString(json['comment_by']) ?? asString(json['owner']),
        commentEmail: asString(json['comment_email']),
        creation: asDateTime(json['creation']),
      );
}

class OrderWorkflowAction {
  const OrderWorkflowAction({
    required this.action,
    this.nextState,
    this.allowed,
  });

  final String action;
  final String? nextState;
  final String? allowed;

  factory OrderWorkflowAction.fromJson(Map<String, dynamic> json) =>
      OrderWorkflowAction(
        action: asString(json['action']) ?? '',
        nextState: asString(json['next_state']),
        allowed: asString(json['allowed']),
      );
}

class OrderPdfInfo {
  const OrderPdfInfo({
    required this.name,
    required this.fileName,
    required this.fileUrl,
    this.printFormat,
  });

  final String name;
  final String fileName;
  final String fileUrl;
  final String? printFormat;

  factory OrderPdfInfo.fromJson(Map<String, dynamic> json) => OrderPdfInfo(
        name: asString(json['name']) ?? '',
        fileName: asString(json['file_name']) ?? '',
        fileUrl: asString(json['file_url']) ?? '',
        printFormat: asString(json['print_format']),
      );
}

class OrderResult {
  const OrderResult({
    required this.order,
    this.warnings = const [],
    this.credit,
    this.conflict = false,
    this.reason,
    this.comments = const [],
    this.actions = const [],
    this.editable,
  });

  final SalesOrder order;
  final List<OrderWarning> warnings;
  final CreditStatus? credit;
  final bool conflict;
  final String? reason;
  final List<OrderComment> comments;
  final List<OrderWorkflowAction> actions;
  final bool? editable;

  bool get canEdit {
    if (editable != null) return editable!;
    if (!order.isDraft) return false;
    final state = order.workflowState;
    return state == null || state.isEmpty || state == 'Draf' || state == 'Ditolak';
  }

  factory OrderResult.fromJson(Map<String, dynamic> json) {
    final orderRaw = asMap(json['order']);
    final creditRaw = json['credit'];
    final actions = <OrderWorkflowAction>[];
    final seenActions = <String>{};
    for (final raw in asList(json['actions'])) {
      final action = OrderWorkflowAction.fromJson(asMap(raw));
      if (action.action.isEmpty || !seenActions.add(action.action)) continue;
      actions.add(action);
    }
    return OrderResult(
      order: SalesOrder.fromJson(orderRaw),
      warnings: asList(json['warnings'])
          .map((e) => OrderWarning.fromJson(asMap(e)))
          .toList(),
      credit: creditRaw is Map ? CreditStatus.fromJson(asMap(creditRaw)) : null,
      conflict: asBool(json['conflict']),
      reason: asString(json['reason']),
      comments: asList(json['comments'])
          .map((e) => OrderComment.fromJson(asMap(e)))
          .toList(),
      actions: actions,
      editable: json.containsKey('editable') ? asBool(json['editable']) : null,
    );
  }
}

class OrderMutationResult {
  const OrderMutationResult({
    required this.status,
    this.result,
    this.message,
  });

  final String status;
  final OrderResult? result;
  final String? message;

  bool get isSuccess => status == 'success';
  bool get isExists => status == 'exists';
  bool get isConflict => status == 'conflict';
}
