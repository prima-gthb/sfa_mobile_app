import '../utils/json_utils.dart';

class CreditStatus {
  const CreditStatus({
    required this.customer,
    this.company,
    this.creditLimit = 0,
    this.outstanding = 0,
    this.extraAmount = 0,
    this.projectedOutstanding = 0,
    this.remaining,
    this.bypass = false,
    this.exceeded = false,
    this.exceedAmount = 0,
    this.creditLimitAction = 'Warn',
  });

  final String customer;
  final String? company;
  final double creditLimit;
  final double outstanding;
  final double extraAmount;
  final double projectedOutstanding;
  final double? remaining;
  final bool bypass;
  final bool exceeded;
  final double exceedAmount;
  final String creditLimitAction;

  bool get isBlockAction => creditLimitAction.toLowerCase() == 'block';
  bool get hasLimit => creditLimit > 0;

  factory CreditStatus.fromJson(Map<String, dynamic> json) => CreditStatus(
        customer: asString(json['customer']) ?? '',
        company: asString(json['company']),
        creditLimit: asDouble(json['credit_limit']) ?? 0,
        outstanding: asDouble(json['outstanding']) ?? 0,
        extraAmount: asDouble(json['extra_amount']) ?? 0,
        projectedOutstanding: asDouble(json['projected_outstanding']) ?? 0,
        remaining: asDouble(json['remaining']),
        bypass: asBool(json['bypass']),
        exceeded: asBool(json['exceeded']),
        exceedAmount: asDouble(json['exceed_amount']) ?? 0,
        creditLimitAction: asString(json['credit_limit_action']) ?? 'Warn',
      );

  Map<String, dynamic> toJson() => {
        'customer': customer,
        'company': company,
        'credit_limit': creditLimit,
        'outstanding': outstanding,
        'extra_amount': extraAmount,
        'projected_outstanding': projectedOutstanding,
        'remaining': remaining,
        'bypass': bypass,
        'exceeded': exceeded,
        'exceed_amount': exceedAmount,
        'credit_limit_action': creditLimitAction,
      };
}
