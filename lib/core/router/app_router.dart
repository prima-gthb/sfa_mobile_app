import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/attendance/attendance_screen.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/billing/billing_screen.dart';
import '../../features/billing/payment_draft_screen.dart';
import '../../features/billing/payment_receipt_screen.dart';
import '../../features/canvass/canvass_history_screen.dart';
import '../../features/canvass/canvass_invoice_screen.dart';
import '../../features/canvass/canvass_payment_screen.dart';
import '../../features/canvass/canvass_return_screen.dart';
import '../../features/canvass/canvass_screen.dart';
import '../../features/canvass/canvass_stock_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/expense/expense_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/orders/order_create_screen.dart';
import '../../features/orders/order_detail_screen.dart';
import '../../features/orders/order_edit_screen.dart';
import '../../features/orders/order_receipt_screen.dart';
import '../../features/outlets/geo_tag_screen.dart';
import '../../features/outlets/noo_request_screen.dart';
import '../../features/outlets/outlet_detail_screen.dart';
import '../../features/outlets/submission_status_screen.dart';
import '../../core/printer/print_receipt_screen.dart';
import '../../core/models/sales_order.dart';
import '../../features/stock/stock_search_screen.dart';
import '../../features/sync/offline_receipt_screen.dart';
import '../../features/visits/checkin_screen.dart';
import '../../features/visits/visit_detail_screen.dart';

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _AuthListenable(ref);
  ref.onDispose(listenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: listenable,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final onSplash = location == '/splash';
      final onLogin = location == '/login';

      if (auth.status == AuthStatus.bootstrapping) {
        return onSplash ? null : '/splash';
      }
      if (auth.isAuthorizing || !auth.isLoggedIn) {
        return onLogin ? null : '/login';
      }
      if (onSplash || onLogin) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/home', builder: (_, _) => const HomeShell()),
      GoRoute(path: '/attendance', builder: (_, _) => const AttendanceScreen()),
      GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen()),
      GoRoute(path: '/billing', builder: (_, _) => const BillingScreen()),
      GoRoute(path: '/expense', builder: (_, _) => const ExpenseScreen()),
      GoRoute(path: '/canvass', builder: (_, _) => const CanvassScreen()),
      GoRoute(path: '/canvass-invoice', builder: (_, _) => const CanvassInvoiceScreen()),
      GoRoute(path: '/canvass-payment', builder: (_, _) => const CanvassPaymentScreen()),
      GoRoute(path: '/canvass-return', builder: (_, _) => const CanvassReturnScreen()),
      GoRoute(path: '/canvass-history', builder: (_, _) => const CanvassHistoryScreen()),
      GoRoute(path: '/canvass-stock', builder: (_, _) => const CanvassStockScreen()),
      GoRoute(
        path: '/receipt/:name',
        builder: (_, state) => PrintReceiptScreen(name: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/payment-receipt/:name',
        builder: (_, state) =>
            PaymentReceiptScreen(name: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/offline-receipt/:name',
        builder: (_, state) =>
            OfflineReceiptScreen(opUuid: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/payment-draft',
        redirect: (_, state) {
          final query = state.uri.queryParameters;
          return (query['invoice'] ?? '').isEmpty || (query['customer'] ?? '').isEmpty
              ? '/billing'
              : null;
        },
        builder: (_, state) {
          final query = state.uri.queryParameters;
          final dueRaw = query['due'] ?? '';
          final availableRaw = query['available'];
          return PaymentDraftScreen(
            invoice: query['invoice']!,
            customer: query['customer']!,
            customerName: query['name'],
            outstanding: double.tryParse(query['amount'] ?? '') ?? 0,
            available: availableRaw == null ? null : double.tryParse(availableRaw),
            pendingConfirmation: double.tryParse(query['pending'] ?? '') ?? 0,
            dueDate: dueRaw.isEmpty ? null : DateTime.tryParse(dueRaw),
            storeVisit: query['visit'],
          );
        },
      ),
      GoRoute(path: '/outlet-new', builder: (_, _) => const NooRequestScreen()),
      GoRoute(
        path: '/submissions',
        builder: (_, _) => const SubmissionStatusScreen(),
      ),
      GoRoute(
        path: '/stock',
        builder: (_, state) {
          final query = state.uri.queryParameters;
          return StockSearchScreen(
            customer: query['customer'],
            customerName: query['name'],
            warehouse: query['warehouse'],
            pickMode: query['pick'] == '1',
          );
        },
      ),
      GoRoute(
        path: '/order-new',
        redirect: (_, state) =>
            (state.uri.queryParameters['customer'] ?? '').isEmpty ? '/home' : null,
        builder: (_, state) {
          final query = state.uri.queryParameters;
          return OrderCreateScreen(
            customer: query['customer']!,
            customerName: query['name'],
            visitName: query['visit'],
          );
        },
      ),
      GoRoute(
        path: '/order/:name',
        builder: (_, state) =>
            OrderDetailScreen(name: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/order-edit/:name',
        builder: (_, state) =>
            OrderEditScreen(name: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/order-receipt/:name',
        builder: (_, state) => OrderReceiptScreen(
          name: state.pathParameters['name']!,
          offline: state.uri.queryParameters['offline'] == '1',
          initialOrder: state.extra is SalesOrder ? state.extra as SalesOrder : null,
        ),
      ),
      GoRoute(
        path: '/outlet/:name',
        builder: (_, state) =>
            OutletDetailScreen(customer: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/geo-tag/:name',
        builder: (_, state) =>
            GeoTagScreen(customer: state.pathParameters['name']!),
      ),
      GoRoute(
        path: '/checkin/:name',
        builder: (_, state) => CheckinScreen(
          customer: state.pathParameters['name']!,
          routePlanStop: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: '/visit/:name',
        builder: (_, state) =>
            VisitDetailScreen(name: state.pathParameters['name']!),
      ),
    ],
  );
});
