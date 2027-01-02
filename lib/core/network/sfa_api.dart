import 'dart:typed_data';

import '../models/attendance.dart';
import '../models/billing.dart';
import '../models/canvass.dart';
import '../models/credit.dart';
import '../models/expense.dart';
import '../models/outlet.dart';
import '../models/outlet_history.dart';
import '../models/sales_order.dart';
import '../models/sfa_config.dart';
import '../models/stock.dart';
import '../models/submission.dart';
import '../models/supervision.dart';
import '../models/sync.dart';
import '../models/today_route.dart';
import '../models/user_profile.dart';
import '../models/visit.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

Map<String, dynamic> _map(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const {};
}

class SfaApi {
  SfaApi(this.client);

  final ApiClient client;

  Future<UserProfile> fetchMe() async =>
      UserProfile.fromJson(_map(await client.getData('auth.me')));

  Future<SfaConfig> fetchConfig() async =>
      SfaConfig.fromJson(_map(await client.getData('auth.app_config')));

  Future<Map<String, dynamic>> logClientError({
    required String message,
    String? stack,
    String? context,
  }) async => _map(
    await client.postData(
      'diagnostics.log_client_error',
      data: {
        'message': message,
        'stack': ?stack,
        'context': ?context,
      },
    ),
  );

  // ----------------------------------------------------------------- outlets
  Future<List<Outlet>> listOutlets({
    String? search,
    String? territory,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'outlet.list_outlets',
      query: {'search': search, 'territory': territory, 'limit': limit},
    );
    return asList(data).map((e) => Outlet.fromJson(_map(e))).toList();
  }

  Future<OutletDetail> outletDetail(String customer) async {
    final data = await client.getData('outlet.outlet_detail', query: {'customer': customer});
    return OutletDetail.fromJson(_map(data));
  }

  Future<OutletHistory> outletHistory(String customer, {int limit = 25}) async {
    final data = await client.getData(
      'outlet.history',
      query: {'customer': customer, 'limit': limit},
    );
    return OutletHistory.fromJson(_map(data));
  }

  Future<List<Outlet>> nearbyOutlets({
    required double latitude,
    required double longitude,
    double radiusKm = 5,
    int limit = 20,
  }) async {
    final data = await client.getData(
      'outlet.nearby',
      query: {
        'latitude': latitude,
        'longitude': longitude,
        'radius_km': radiusKm,
        'limit': limit,
      },
    );
    return asList(data).map((e) => Outlet.fromJson(_map(e))).toList();
  }

  Future<Map<String, dynamic>> createOutletRequest(Map<String, dynamic> payload) async =>
      _map(await client.postData('outlet.create_request', data: payload));

  Future<Map<String, dynamic>> createGeoTag(Map<String, dynamic> payload) async =>
      _map(await client.postData('outlet.create_geo_tag', data: payload));

  Future<List<SubmissionItem>> outletRequestList({
    String? status,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'outlet.request_list',
      query: {'status': status, 'limit': limit},
    );
    return asList(data)
        .map((e) => SubmissionItem.fromOutletRequestJson(_map(e)))
        .toList();
  }

  Future<List<SubmissionItem>> geoTagList({
    String? status,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'outlet.geo_tag_list',
      query: {'status': status, 'limit': limit},
    );
    return asList(data)
        .map((e) => SubmissionItem.fromGeoTagJson(_map(e)))
        .toList();
  }

  // ----------------------------------------------------------------- route
  Future<TodayRoute> todayRoute() async =>
      TodayRoute.fromJson(_map(await client.getData('route.today')));

  // ----------------------------------------------------------------- visits
  Future<Visit> checkin(Map<String, dynamic> payload) async =>
      Visit.fromJson(_map(await client.postData('visit.checkin', data: payload)));

  Future<Visit> checkout(Map<String, dynamic> payload) async =>
      Visit.fromJson(_map(await client.postData('visit.checkout', data: payload)));

  Future<List<Visit>> listVisits({
    String? dateFrom,
    String? dateTo,
    String? status,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'visit.list_visits',
      query: {
        'date_from': dateFrom,
        'date_to': dateTo,
        'status': status,
        'limit': limit,
      },
    );
    return asList(data).map((e) => Visit.fromJson(_map(e))).toList();
  }

  Future<Visit> visitDetail(String name) async =>
      Visit.fromJson(_map(await client.getData('visit.detail', query: {'name': name})));

  Future<String> uploadPrivateFile(
    Uint8List bytes, {
    required String filename,
  }) => client.uploadFile(bytes, filename: filename, isPrivate: true);

  // ----------------------------------------------------------------- attendance
  Future<AttendanceStatus> attendanceStatus() async =>
      AttendanceStatus.fromJson(_map(await client.getData('attendance.status')));

  Future<AttendanceLog> attendanceCheckin(Map<String, dynamic> payload) async =>
      AttendanceLog.fromJson(
        _map(await client.postData('attendance.checkin', data: payload)),
      );

  Future<AttendanceLog> attendanceCheckout(Map<String, dynamic> payload) async =>
      AttendanceLog.fromJson(
        _map(await client.postData('attendance.checkout', data: payload)),
      );

  Future<List<AttendanceLog>> attendanceHistory({int limit = 30}) async {
    final data = await client.getData('attendance.history', query: {'limit': limit});
    return asList(data).map((e) => AttendanceLog.fromJson(_map(e))).toList();
  }

  // ----------------------------------------------------------------- location
  Future<Map<String, dynamic>> consentStatus() async =>
      _map(await client.getData('location.consent_status'));

  Future<Map<String, dynamic>> giveConsent({
    bool consentGiven = true,
    String version = 'v1',
  }) async =>
      _map(
        await client.postData(
          'location.give_consent',
          data: {'consent_given': consentGiven ? 1 : 0, 'consent_version': version},
        ),
      );

  Future<Map<String, dynamic>> pushLocations(List<Map<String, dynamic>> points) async =>
      _map(await client.postData('location.push', data: {'points': points}));

  // ----------------------------------------------------------------- stock & pricing
  Future<StockSearchResult> searchStock({
    String? search,
    String? barcode,
    String? customer,
    String? warehouse,
    double qty = 1,
    String? uom,
    int limit = 30,
    bool activeOnly = true,
  }) async {
    final data = await client.getData(
      'stock.search_items',
      query: {
        'search': search,
        'barcode': barcode,
        'customer': customer,
        'warehouse': warehouse,
        'qty': qty,
        'uom': uom,
        'limit': limit,
        'active_only': activeOnly ? 1 : 0,
      },
    );
    return StockSearchResult.fromJson(_map(data));
  }

  Future<StockItem> stockItemDetail(
    String itemCode, {
    String? customer,
    String? warehouse,
    double qty = 1,
    String? uom,
    bool activeOnly = true,
  }) async {
    final data = await client.getData(
      'stock.item_detail',
      query: {
        'item_code': itemCode,
        'customer': customer,
        'warehouse': warehouse,
        'qty': qty,
        'uom': uom,
        'active_only': activeOnly ? 1 : 0,
      },
    );
    return StockItem.fromJson(_map(_map(data)['item'] ?? _map(data)));
  }

  Future<CreditStatus> creditStatus(String customer) async {
    final data = await client.getData('order.credit_status', query: {'customer': customer});
    return CreditStatus.fromJson(_map(data));
  }

  // ----------------------------------------------------------------- sales orders
  Future<OrderMutationResult> createOrderDraft(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('order.create_draft', data: payload);
    return _orderMutation(envelope);
  }

  Future<OrderMutationResult> updateOrderDraft(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('order.update_draft', data: payload);
    return _orderMutation(envelope);
  }

  OrderMutationResult _orderMutation(ApiEnvelope envelope) {
    OrderResult? result;
    if (envelope.data is Map && _map(envelope.data)['order'] is Map) {
      result = OrderResult.fromJson(_map(envelope.data));
    }
    return OrderMutationResult(
      status: envelope.status,
      result: result,
      message: envelope.message,
    );
  }

  Future<List<SalesOrder>> listOrders({
    String? status,
    String? customer,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'order.list_orders',
      query: {'status': status, 'customer': customer, 'limit': limit},
    );
    return asList(data).map((e) => SalesOrder.fromJson(_map(e))).toList();
  }

  Future<OrderResult> orderDetail(String name) async {
    final data = await client.getData('order.detail', query: {'name': name});
    return OrderResult.fromJson(_map(data));
  }

  Future<OrderMutationResult> orderWorkflowAction({
    required String name,
    required String action,
  }) async {
    final envelope = await client.postEnvelope(
      'order.workflow_action',
      data: {'name': name, 'action': action},
    );
    return _orderMutation(envelope);
  }

  Future<OrderPdfInfo> orderPrintPdf(String name, {String? printFormat}) async {
    final data = await client.getData(
      'order.print_pdf',
      query: {'name': name, 'print_format': printFormat},
    );
    return OrderPdfInfo.fromJson(_map(data));
  }

  // ----------------------------------------------------------------- sync
  Future<SyncPullData> syncPull({
    String? customerCursor,
    String? itemCursor,
    bool? includeExtras,
  }) async => SyncPullData.fromJson(
    _map(
      await client.getData(
        'sync.pull',
        query: {
          'customer_cursor': customerCursor,
          'item_cursor': itemCursor,
          if (includeExtras != null) 'include_extras': includeExtras ? 1 : 0,
        },
      ),
    ),
  );

  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    final data = await client.postData(
      'sync.push',
      data: {
        'operations': operations,
        'sync_uuid': ?syncUuid,
      },
    );
    return SyncPushResult.fromJson(_map(data));
  }

  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async =>
      _map(await client.postData('sync.log', data: payload));

  // ----------------------------------------------------------------- billing
  Future<BillingOutstandingResult> billingOutstanding({
    String? fromDate,
    String? toDate,
    String? customer,
    String? salesPerson,
    bool onlyOverdue = false,
    int limit = 100,
  }) async {
    final data = await client.getData(
      'billing.outstanding',
      query: {
        'from_date': fromDate,
        'to_date': toDate,
        'customer': customer,
        'sales_person': salesPerson,
        'only_overdue': onlyOverdue ? 1 : 0,
        'limit': limit,
      },
    );
    return BillingOutstandingResult.fromJson(_map(data));
  }

  Future<List<PaymentMode>> billingPaymentModes({String? company}) async {
    final data = await client.getData(
      'billing.payment_modes',
      query: {'company': company},
    );
    return asList(_map(data)['modes_of_payment'])
        .map((e) => PaymentMode.fromJson(_map(e)))
        .toList();
  }

  Future<PaymentMutationResult> createPaymentDraft(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('billing.payment_draft', data: payload);
    return _paymentMutation(envelope);
  }

  PaymentMutationResult _paymentMutation(ApiEnvelope envelope) {
    PaymentEntryDraft? payment;
    var conflict = false;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['payment'] is Map) {
        payment = PaymentEntryDraft.fromJson(_map(data['payment']));
      }
      conflict = asBool(data['conflict']);
    }
    return PaymentMutationResult(
      status: envelope.status,
      payment: payment,
      message: envelope.message,
      conflict: conflict,
    );
  }

  Future<PaymentDraftListResult> paymentDraftList({
    String? status,
    int limit = 50,
  }) async {
    final data = await client.getData(
      'billing.payment_draft_list',
      query: {'status': status, 'limit': limit},
    );
    return PaymentDraftListResult.fromJson(_map(data));
  }

  Future<PaymentEntryDraft> paymentDraftDetail({String? name, String? uuid}) async {
    final data = await client.getData(
      'billing.payment_draft_detail',
      query: {'name': name, 'uuid': uuid},
    );
    return PaymentEntryDraft.fromJson(_map(_map(data)['payment']));
  }

  Future<PaymentMutationResult> submitPayment({String? name, String? uuid}) async {
    final envelope = await client.postEnvelope(
      'billing.submit_payment',
      data: {'name': name, 'uuid': uuid},
    );
    return _paymentMutation(envelope);
  }

  // ----------------------------------------------------------------- expense
  Future<ExpenseOptions> expenseOptions() async =>
      ExpenseOptions.fromJson(_map(await client.getData('expense.options')));

  Future<ExpenseClaimMutationResult> createExpenseClaim(
    Map<String, dynamic> payload,
  ) async {
    final envelope = await client.postEnvelope(
      'expense.create_claim',
      data: payload,
    );
    ExpenseClaim? claim;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['claim'] is Map) {
        claim = ExpenseClaim.fromJson(_map(data['claim']));
      } else if (data.isNotEmpty) {
        claim = ExpenseClaim.fromJson(data);
      }
    }
    return ExpenseClaimMutationResult(
      status: envelope.status,
      claim: claim,
      message: envelope.message,
    );
  }

  Future<List<ExpenseClaim>> listExpenseClaims({int limit = 50}) async {
    final data = await client.getData(
      'expense.list_claims',
      query: {'limit': limit},
    );
    return asList(_map(data)['claims'])
        .map((e) => ExpenseClaim.fromJson(_map(e)))
        .toList();
  }

  Future<ExpenseClaim> expenseClaimDetail(String name) async {
    final data = await client.getData(
      'expense.detail',
      query: {'name': name},
    );
    return ExpenseClaim.fromJson(_map(data));
  }

  // --------------------------------------------------------------- dashboard
  Future<DashboardData> dashboardMe({
    String period = 'today',
    String? fromDate,
    String? toDate,
  }) async {
    final data = await client.getData(
      'dashboard.me',
      query: {'period': period, 'from_date': fromDate, 'to_date': toDate},
    );
    return DashboardData.fromJson(_map(data));
  }


  // ---------------------------------------------------------------- canvass
  Future<CanvassWarehouses> canvassVehicleWarehouses() async {
    final data = await client.getData('canvass.vehicle_warehouses');
    return CanvassWarehouses.fromJson(_map(data));
  }

  Future<CanvassSessionMutationResult> canvassSessionOpen(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.session_open', data: payload);
    CanvassSession? session;
    var conflict = false;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['session'] is Map) session = CanvassSession.fromJson(_map(data['session']));
      conflict = asBool(data['conflict']);
    }
    return CanvassSessionMutationResult(
      status: envelope.status,
      session: session,
      message: envelope.message,
      conflict: conflict,
    );
  }

  Future<CanvassSession?> canvassCurrent() async {
    final data = _map(await client.getData('canvass.current'));
    if (data['session'] is Map) return CanvassSession.fromJson(_map(data['session']));
    return null;
  }

  Future<CanvassSessionMutationResult> canvassCloseSession({
    required String name,
    required double depositedAmount,
    List<Map<String, dynamic>> deposits = const [],
    String? notes,
  }) async {
    final envelope = await client.postEnvelope(
      'canvass.session_close',
      data: {
        'name': name,
        'deposited_amount': depositedAmount,
        'deposits': deposits,
        'notes': notes,
      },
    );
    CanvassSession? session;
    if (envelope.data is Map && _map(envelope.data)['session'] is Map) {
      session = CanvassSession.fromJson(_map(_map(envelope.data)['session']));
    }
    return CanvassSessionMutationResult(
      status: envelope.status,
      session: session,
      message: envelope.message,
    );
  }

  Future<CanvassSessionMutationResult> canvassReconcile({
    required String name,
    String? notes,
  }) async {
    final envelope = await client.postEnvelope(
      'canvass.session_reconcile',
      data: {'name': name, 'notes': notes},
    );
    CanvassSession? session;
    if (envelope.data is Map && _map(envelope.data)['session'] is Map) {
      session = CanvassSession.fromJson(_map(_map(envelope.data)['session']));
    }
    return CanvassSessionMutationResult(
      status: envelope.status,
      session: session,
      message: envelope.message,
    );
  }

  Future<List<CanvassSession>> canvassSessionList({String? status, int limit = 30}) async {
    final data = await client.getData(
      'canvass.session_list',
      query: {'status': status, 'limit': limit},
    );
    return asList(_map(data)['sessions'])
        .map((e) => CanvassSession.fromJson(_map(e)))
        .toList();
  }

  Future<CanvassSession> canvassSessionDetail(String name) async {
    final data = await client.getData('canvass.session_detail', query: {'name': name});
    return CanvassSession.fromJson(_map(_map(data)['session']));
  }

  Future<CanvassStockResult> canvassVehicleStock({String? session, String? warehouse}) async {
    final data = await client.getData(
      'canvass.vehicle_stock',
      query: {'session': session, 'warehouse': warehouse},
    );
    return CanvassStockResult.fromJson(_map(data));
  }

  Future<CanvassInvoiceMutationResult> canvassCreateInvoice(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.invoice', data: payload);
    return _canvassInvoiceMutation(envelope);
  }

  Future<CanvassInvoiceMutationResult> canvassCreateReturn(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.create_return', data: payload);
    return _canvassInvoiceMutation(envelope);
  }

  CanvassInvoiceMutationResult _canvassInvoiceMutation(ApiEnvelope envelope) {
    CanvassInvoice? invoice;
    var conflict = false;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['invoice'] is Map) invoice = CanvassInvoice.fromJson(_map(data['invoice']));
      conflict = asBool(data['conflict']);
    }
    return CanvassInvoiceMutationResult(
      status: envelope.status,
      invoice: invoice,
      message: envelope.message,
      conflict: conflict,
    );
  }

  Future<CanvassPaymentMutationResult> canvassCreatePayment(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.payment', data: payload);
    PaymentEntryDraft? payment;
    var conflict = false;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['payment'] is Map) payment = PaymentEntryDraft.fromJson(_map(data['payment']));
      conflict = asBool(data['conflict']);
    }
    return CanvassPaymentMutationResult(
      status: envelope.status,
      payment: payment,
      message: envelope.message,
      conflict: conflict,
    );
  }

  Future<CanvassInvoice> canvassInvoiceDetail(String name) async {
    final data = await client.getData('canvass.invoice_detail', query: {'name': name});
    return CanvassInvoice.fromJson(_map(_map(data)['invoice']));
  }

  Future<CanvassHistory> canvassHistory({int limit = 50}) async {
    final data = await client.getData('canvass.history', query: {'limit': limit});
    return CanvassHistory.fromJson(_map(data));
  }

  Future<CanvassStockMutationResult> canvassStockLoad(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.stock_load', data: payload);
    return _canvassStockMutation(envelope);
  }

  Future<CanvassStockMutationResult> canvassStockReturn(Map<String, dynamic> payload) async {
    final envelope = await client.postEnvelope('canvass.stock_return', data: payload);
    return _canvassStockMutation(envelope);
  }

  CanvassStockMutationResult _canvassStockMutation(ApiEnvelope envelope) {
    CanvassStockEntry? entry;
    CanvassSession? session;
    var conflict = false;
    if (envelope.data is Map) {
      final data = _map(envelope.data);
      if (data['stock_entry'] is Map) {
        entry = CanvassStockEntry.fromJson(_map(data['stock_entry']));
      }
      if (data['session'] is Map) {
        session = CanvassSession.fromJson(_map(data['session']));
      }
      conflict = asBool(data['conflict']);
    }
    return CanvassStockMutationResult(
      status: envelope.status,
      stockEntry: entry,
      session: session,
      message: envelope.message,
      conflict: conflict,
    );
  }

}
