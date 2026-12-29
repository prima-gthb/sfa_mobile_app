import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/supervision.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';

Map<String, dynamic> _summaryRow({String sp = 'SP-1'}) => {
      'sales_person': sp,
      'sales_person_name': 'Sales $sp',
      'employee': 'EMP-1',
      'user': 'sales@example.com',
      'target_amount': 310000,
      'actual_amount': 300000,
      'sales_invoice_amount': 250000,
      'order_unbilled_amount': 50000,
      'achievement_pct': 96.8,
      'outstanding_amount': 350000,
      'target_calls': 1,
      'total_calls': 2,
      'additional_calls': 1,
      'effective_calls': 1,
      'strike_rate': 50.0,
      'completed_visits': 2,
      'clocked_in': false,
      'clocked_in_label': 'Belum absen',
      'last_checkin': '2026-12-29 17:00:00',
      'consent_given': true,
      'attendance': {
        'clocked_in': false,
        'last_log_type': 'OUT',
        'today_in': '2026-12-29 08:00:00',
        'today_out': '2026-12-29 17:00:00',
        'today_logs': 2,
        'mock_today': false,
      },
      'last_location': {
        'name': 'LL-1',
        'recorded_at': '2026-12-29 09:30:00',
        'latitude': -5.1415,
        'longitude': 119.4315,
        'accuracy': 8,
      },
      'last_sync': {
        'name': 'SYNC-1',
        'sync_type': 'Push',
        'status': 'Success',
        'finished_at': '2026-12-29 17:00:00',
        'total_records': 2,
      },
    };

void main() {
  test('model billing: outstanding dan payment entry draft', () {
    final invoice = OutstandingInvoice.fromJson({
      'name': 'ACC-SINV-0001',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'company': 'Prima Plantation',
      'posting_date': '2026-12-09',
      'due_date': '2026-12-24',
      'grand_total': 100000,
      'outstanding_amount': 100000,
      'currency': 'IDR',
      'status': 'Overdue',
      'is_overdue': 1,
      'days_overdue': 5,
      'sales_person': 'SP-1',
    });
    expect(invoice.name, 'ACC-SINV-0001');
    expect(invoice.isOverdue, isTrue);
    expect(invoice.daysOverdue, 5);
    expect(invoice.outstandingAmount, 100000);
    expect(invoice.dueDate, DateTime(2026, 12, 24));

    final result = BillingOutstandingResult.fromJson({
      'invoices': [
        {
          'name': 'ACC-SINV-0001',
          'customer': 'CUST-1',
          'outstanding_amount': 100000,
          'is_overdue': 1,
        },
      ],
      'summary': {
        'count': 1,
        'total_outstanding': 100000,
        'overdue_count': 1,
        'overdue_outstanding': 100000,
        'as_of_date': '2026-12-29',
      },
    });
    expect(result.invoices, hasLength(1));
    expect(result.summary.overdueCount, 1);
    expect(result.summary.totalOutstanding, 100000);

    final mode = PaymentMode.fromJson({
      'mode_of_payment': 'Cash',
      'type': 'Cash',
      'default_account': '1111.001 - Kas Kecil - PP',
      'configured': true,
    });
    expect(mode.modeOfPayment, 'Cash');
    expect(mode.configured, isTrue);

    final payment = PaymentEntryDraft.fromJson({
      'name': 'ACC-PAY-0001',
      'custom_sfa_uuid': 'uid-1',
      'custom_sfa_sales_person': 'SP-1',
      'party': 'CUST-1',
      'party_name': 'Toko Makmur',
      'company': 'Prima Plantation',
      'posting_date': '2026-12-29',
      'mode_of_payment': 'Cash',
      'paid_amount': 100000,
      'received_amount': 100000,
      'reference_no': 'TRX-1',
      'docstatus': 0,
      'references': [
        {
          'reference_doctype': 'Sales Invoice',
          'reference_name': 'ACC-SINV-0001',
          'allocated_amount': 100000,
          'outstanding_amount': 100000,
        },
      ],
    });
    expect(payment.name, 'ACC-PAY-0001');
    expect(payment.customer, 'CUST-1');
    expect(payment.isDraft, isTrue);
    expect(payment.references.single.referenceName, 'ACC-SINV-0001');
    expect(payment.references.single.allocatedAmount, 100000);
  });

  test('model supervisi dan dashboard', () {
    final summary = SupervisionSummary.fromJson({
      'period': {'period': 'day', 'from_date': '2026-12-29', 'to_date': '2026-12-29'},
      'rows': [_summaryRow()],
      'totals': {
        'target_amount': 310000,
        'actual_amount': 300000,
        'outstanding_amount': 350000,
        'total_calls': 2,
        'effective_calls': 1,
        'strike_rate': 50.0,
        'achievement_pct': 96.8,
      },
      'server_time': '2026-12-29 17:00:00',
    });
    expect(summary.period.period, 'day');
    expect(summary.rows.single.displayName, 'Sales SP-1');
    expect(summary.rows.single.strikeRate, 50);
    expect(summary.rows.single.lastLocation?.name, 'LL-1');
    expect(summary.rows.single.lastSync?.name, 'SYNC-1');
    expect(summary.rows.single.attendance?.mockToday, isFalse);
    expect(summary.totals.actualAmount, 300000);

    final team = SupervisionTeam.fromJson({
      'members': [
        {
          'sales_person': 'SP-1',
          'sales_person_name': 'Sales SP-1',
          'clocked_in': true,
          'today_visits_count': 2,
          'attendance': {'clocked_in': true, 'mock_today': true},
          'last_visit': {'name': 'SV-1', 'customer_name': 'Toko A', 'status': 'Completed'},
          'last_sync': {'name': 'SYNC-1', 'status': 'Success'},
        },
      ],
    });
    expect(team.members.single.clockedIn, isTrue);
    expect(team.members.single.attendance?.mockToday, isTrue);
    expect(team.members.single.lastVisit?.name, 'SV-1');
    expect(team.members.single.todayVisitsCount, 2);

    final routes = SupervisionRoutes.fromJson({
      'period': {'period': 'day', 'from_date': '2026-12-29', 'to_date': '2026-12-29'},
      'routes': [
        {
          'route_plan': 'RP-1',
          'sales_person': 'SP-1',
          'sales_person_name': 'Sales SP-1',
          'visit_date': '2026-12-29',
          'week_of_month': 4,
          'summary': {
            'planned': 1,
            'visited': 1,
            'completed': 1,
            'missed': 0,
            'additional': 1,
          },
          'stops': [
            {
              'customer': 'CUST-1',
              'customer_name': 'Toko A',
              'sequence': 1,
              'actual_status': 'Completed',
              'visit': {'name': 'SV-1', 'status': 'Completed', 'geo_status': 'Within Radius'},
            },
          ],
          'additional_visits': [
            {'name': 'SV-2', 'customer': 'CUST-2', 'customer_name': 'Toko B'},
          ],
        },
      ],
    });
    expect(routes.routes.single.routePlan, 'RP-1');
    expect(routes.routes.single.summary.additional, 1);
    expect(routes.routes.single.stops.single.visit?.status, 'Completed');
    expect(routes.routes.single.additionalVisits.single.customer, 'CUST-2');

    final alerts = SupervisionAlertResult.fromJson({
      'period': {'period': 'day', 'from_date': '2026-12-29', 'to_date': '2026-12-29'},
      'alerts': [
        {
          'type': 'visit',
          'code': 'outside_radius',
          'severity': 'warning',
          'sales_person_name': 'Sales SP-1',
          'visit': 'SV-1',
          'message': 'Check-in di luar radius outlet (150 m).',
          'date': '2026-12-29',
        },
      ],
      'counts': {'outside_radius': 1, 'mock_location': 2},
    });
    expect(alerts.alerts.single.code, 'outside_radius');
    expect(alerts.counts['mock_location'], 2);

    final location = SupervisionLocation.fromJson({
      'date': '2026-12-29',
      'retention_days': 30,
      'retention_cutoff': '2026-11-29',
      'members': [
        {
          'sales_person': 'SP-1',
          'sales_person_name': 'Sales SP-1',
          'consent_given': true,
          'attendance': {'today_in': '2026-12-29 08:00:00', 'today_out': '2026-12-29 17:00:00'},
          'point_count': 1,
          'points': [
            {
              'name': 'LL-1',
              'recorded_at': '2026-12-29 09:30:00',
              'latitude': -5.1415,
              'longitude': 119.4315,
              'accuracy': 8,
            },
          ],
          'last_point': {
            'name': 'LL-1',
            'recorded_at': '2026-12-29 09:30:00',
            'latitude': -5.1415,
            'longitude': 119.4315,
          },
          'tracking_window': 'absen masuk - absen pulang',
        },
      ],
    });
    expect(location.retentionDays, 30);
    expect(location.members.single.points, hasLength(1));
    expect(location.members.single.lastPoint?.name, 'LL-1');

    final dashboard = DashboardData.fromJson({
      'period': {'period': 'day', 'from_date': '2026-12-29', 'to_date': '2026-12-29'},
      'summary': _summaryRow(),
      'trend': [
        {'date': '2026-12-29', 'amount': 300000},
      ],
      'recent_visits': [
        {'name': 'SV-2', 'customer_name': 'Toko B', 'status': 'Completed'},
      ],
      'recent_orders': [
        {
          'name': 'SAL-ORD-1',
          'customer_name': 'Toko A',
          'status': 'To Deliver and Bill',
          'workflow_state': 'Disetujui',
          'docstatus': 1,
          'grand_total': 50000,
          'currency': 'IDR',
        },
      ],
      'calls': {
        'target_calls': 1,
        'total_calls': 2,
        'additional_calls': 1,
        'effective_calls': 1,
        'strike_rate': 50.0,
      },
      'outstanding': {'amount': 350000},
    });
    expect(dashboard.summary?.actualAmount, 300000);
    expect(dashboard.trend.single.amount, 300000);
    expect(dashboard.recentVisits.single.name, 'SV-2');
    expect(dashboard.recentOrders.single.name, 'SAL-ORD-1');
    expect(dashboard.calls.effectiveCalls, 1);
    expect(dashboard.outstandingAmount, 350000);
  });

  test('UserProfile getters role', () {
    const profile = UserProfile(
      user: 'u',
      fullName: 'U',
      roles: ['Sales Manager', 'Accounts User'],
    );
    expect(profile.isSalesManager, isTrue);
    expect(profile.isAccountsUser, isTrue);
    expect(profile.isCanvasser, isFalse);
  });

  test('SfaApi tahap 4: endpoint, query, dan envelope', () async {
    final requests = <RequestOptions>[];
    final adapter = _FakeAdapter((options) async {
      requests.add(options);
      final path = options.path;
      if (path.endsWith('billing.outstanding')) {
        return _json({
          'status': 'success',
          'data': {
            'invoices': [
              {'name': 'ACC-SINV-1', 'customer': 'C', 'outstanding_amount': 1000},
            ],
            'summary': {'count': 1, 'total_outstanding': 1000},
          },
        });
      }
      if (path.endsWith('billing.payment_draft')) {
        return _json({
          'status': 'conflict',
          'message': 'Payload berbeda',
          'data': {
            'conflict': true,
            'payment': {'name': 'ACC-PAY-1', 'party': 'C'},
          },
        });
      }
      if (path.endsWith('billing.submit_payment')) {
        return _json({
          'status': 'success',
          'data': {
            'payment': {'name': 'ACC-PAY-1', 'party': 'C', 'docstatus': 1},
          },
        });
      }
      if (path.endsWith('supervision.summary')) {
        return _json({
          'status': 'success',
          'data': {
            'period': {'period': 'week', 'from_date': '2026-12-28', 'to_date': '2027-01-03'},
            'rows': [_summaryRow()],
            'totals': {'total_calls': 2},
          },
        });
      }
      if (path.endsWith('dashboard.me')) {
        return _json({
          'status': 'success',
          'data': {
            'period': {'period': 'month', 'from_date': '2026-12-01', 'to_date': '2026-12-31'},
            'summary': _summaryRow(),
            'outstanding': {'amount': 350000},
          },
        });
      }
      return _json({'status': 'success', 'data': {}});
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => 'token',
      dio: dio,
    );
    final api = SfaApi(client);

    final outstanding = await api.billingOutstanding(onlyOverdue: true, customer: 'C');
    expect(outstanding.invoices.single.name, 'ACC-SINV-1');
    expect(requests.last.uri.queryParameters['only_overdue'], '1');
    expect(requests.last.uri.queryParameters['customer'], 'C');
    expect(
      requests.last.uri.toString(),
      contains('/api/method/sfa_mobile.api.v1.billing.outstanding'),
    );

    final draft = await api.createPaymentDraft({
      'uuid': 'u1',
      'customer': 'C',
      'sales_invoice': 'ACC-SINV-1',
      'mode_of_payment': 'Cash',
    });
    expect(draft.isConflict, isTrue);
    expect(draft.status, 'conflict');
    expect(draft.payment?.name, 'ACC-PAY-1');

    final submitted = await api.submitPayment(name: 'ACC-PAY-1');
    expect(submitted.isSuccess, isTrue);
    expect(submitted.payment?.isSubmitted, isTrue);

    final summary = await api.supervisionSummary(period: 'week', salesPerson: 'SP-1');
    expect(summary.period.period, 'week');
    expect(summary.rows.single.salesPerson, 'SP-1');
    expect(requests.last.uri.queryParameters['period'], 'week');
    expect(requests.last.uri.queryParameters['sales_person'], 'SP-1');

    final dashboard = await api.dashboardMe(period: 'month');
    expect(dashboard.period.period, 'month');
    expect(dashboard.outstandingAmount, 350000);
    expect(requests.last.uri.queryParameters['period'], 'month');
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
