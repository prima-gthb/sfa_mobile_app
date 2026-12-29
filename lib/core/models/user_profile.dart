import '../utils/json_utils.dart';

class UserProfile {
  const UserProfile({
    required this.user,
    required this.fullName,
    this.email,
    this.roles = const [],
    this.employeeName,
    this.employeeNameDisplay,
    this.company,
    this.salesPerson,
    this.territories,
    this.warehouses,
    this.isSfaUser = false,
  });

  final String user;
  final String fullName;
  final String? email;
  final List<String> roles;
  final String? employeeName;
  final String? employeeNameDisplay;
  final String? company;
  final String? salesPerson;
  final List<String>? territories;
  final List<String>? warehouses;
  final bool isSfaUser;

  bool hasRole(String role) => roles.contains(role);
  bool get isSalesManager => hasRole('Sales Manager');
  bool get isAccountsUser => hasRole('Accounts User');
  bool get isCanvasser => hasRole('Canvasser');
  bool get isSalesUser => hasRole('Sales User');
  bool get isStockUser => hasRole('Stock User');

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'];
    final employeeMap = employee is Map ? asMap(employee) : const <String, dynamic>{};
    final territoriesRaw = json['territories'];
    final warehousesRaw = json['warehouses'];
    return UserProfile(
      user: asString(json['user']) ?? '',
      fullName: asString(json['full_name']) ?? asString(json['user']) ?? '',
      email: asString(json['email']),
      roles: asList(json['roles']).map((e) => e.toString()).toList(),
      employeeName: asString(employeeMap['name']),
      employeeNameDisplay: asString(employeeMap['employee_name']),
      company: asString(json['company']) ?? asString(employeeMap['company']),
      salesPerson: asString(json['sales_person']),
      territories: territoriesRaw is List
          ? territoriesRaw.map((e) => e.toString()).toList()
          : null,
      warehouses: warehousesRaw is List
          ? warehousesRaw.map((e) => e.toString()).toList()
          : null,
      isSfaUser: asBool(json['is_sfa_user']),
    );
  }

  Map<String, dynamic> toJson() => {
        'user': user,
        'full_name': fullName,
        'email': email,
        'roles': roles,
        'employee': {
          'name': employeeName,
          'employee_name': employeeNameDisplay,
          'company': company,
        },
        'company': company,
        'sales_person': salesPerson,
        'territories': territories,
        'warehouses': warehouses,
        'is_sfa_user': isSfaUser,
      };
}
