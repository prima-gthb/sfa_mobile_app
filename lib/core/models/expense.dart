import '../utils/json_utils.dart';

class ExpenseType {
  const ExpenseType({required this.name, this.description});

  final String name;
  final String? description;

  factory ExpenseType.fromJson(Map<String, dynamic> json) => ExpenseType(
        name: asString(json['name']) ?? '',
        description: asString(json['description']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
      };
}

class ExpenseOptions {
  const ExpenseOptions({
    this.expenseTypes = const [],
    this.company,
    this.currency,
    this.postingDate,
    this.serverTime,
  });

  final List<ExpenseType> expenseTypes;
  final String? company;
  final String? currency;
  final DateTime? postingDate;
  final DateTime? serverTime;

  factory ExpenseOptions.fromJson(Map<String, dynamic> json) => ExpenseOptions(
        expenseTypes: asList(json['expense_types'])
            .map((e) => ExpenseType.fromJson(asMap(e)))
            .toList(),
        company: asString(json['company']),
        currency: asString(json['currency']),
        postingDate: asDateTime(json['posting_date']),
        serverTime: asDateTime(json['server_time']),
      );

  Map<String, dynamic> toJson() => {
        'expense_types': expenseTypes.map((e) => e.toJson()).toList(),
        'company': company,
        'currency': currency,
        'posting_date': postingDate?.toIso8601String().split('T').first,
        'server_time': serverTime?.toIso8601String(),
      };
}

class ExpenseClaimLine {
  const ExpenseClaimLine({
    this.expenseDate,
    required this.expenseType,
    this.amount = 0,
    this.description,
  });

  final DateTime? expenseDate;
  final String expenseType;
  final double amount;
  final String? description;

  factory ExpenseClaimLine.fromJson(Map<String, dynamic> json) => ExpenseClaimLine(
        expenseDate: asDateTime(json['expense_date']),
        expenseType: asString(json['expense_type']) ?? '',
        amount: asDouble(json['amount']) ?? 0,
        description: asString(json['description']),
      );

  Map<String, dynamic> toJson() => {
        'expense_date': expenseDate?.toIso8601String().split('T').first,
        'expense_type': expenseType,
        'amount': amount,
        'description': description,
      };
}

class ExpenseClaim {
  const ExpenseClaim({
    required this.name,
    this.uuid,
    this.employee,
    this.employeeName,
    this.company,
    this.postingDate,
    this.currency,
    this.totalClaimedAmount = 0,
    this.approvalStatus,
    this.status,
    this.docstatus = 0,
    this.approver,
    this.remark,
    this.expenses = const [],
    this.pendingSync = false,
  });

  final String name;
  final String? uuid;
  final String? employee;
  final String? employeeName;
  final String? company;
  final DateTime? postingDate;
  final String? currency;
  final double totalClaimedAmount;
  final String? approvalStatus;
  final String? status;
  final int docstatus;
  final String? approver;
  final String? remark;
  final List<ExpenseClaimLine> expenses;
  final bool pendingSync;

  bool get isApproved => approvalStatus == 'Approved';
  bool get isDraft => (approvalStatus ?? 'Draft') == 'Draft' && docstatus == 0;

  factory ExpenseClaim.fromJson(Map<String, dynamic> json) => ExpenseClaim(
        name: asString(json['name']) ?? '',
        uuid: asString(json['uuid'] ?? json['custom_sfa_uuid']),
        employee: asString(json['employee']),
        employeeName: asString(json['employee_name']),
        company: asString(json['company']),
        postingDate: asDateTime(json['posting_date']),
        currency: asString(json['currency']),
        totalClaimedAmount: asDouble(json['total_claimed_amount']) ?? 0,
        approvalStatus: asString(json['approval_status']),
        status: asString(json['status']),
        docstatus: asInt(json['docstatus']) ?? 0,
        approver: asString(json['expense_approver']),
        remark: asString(json['remark']),
        expenses: asList(json['expenses'])
            .map((e) => ExpenseClaimLine.fromJson(asMap(e)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'custom_sfa_uuid': uuid,
        'employee': employee,
        'employee_name': employeeName,
        'company': company,
        'posting_date': postingDate?.toIso8601String().split('T').first,
        'currency': currency,
        'total_claimed_amount': totalClaimedAmount,
        'approval_status': approvalStatus,
        'status': status,
        'docstatus': docstatus,
        'expense_approver': approver,
        'remark': remark,
        'expenses': expenses.map((e) => e.toJson()).toList(),
      };
}

class ExpenseClaimMutationResult {
  const ExpenseClaimMutationResult({required this.status, this.claim, this.message});

  final String status;
  final ExpenseClaim? claim;
  final String? message;

  bool get isSynced => status == 'success' || status == 'exists';
  bool get isPending => status == 'pending';
}


DateTime expenseDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool isExpenseDateInFuture(DateTime expenseDate, {DateTime? now}) {
  final today = expenseDateOnly(now ?? DateTime.now());
  return expenseDateOnly(expenseDate).isAfter(today);
}
