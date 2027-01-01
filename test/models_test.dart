import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/models/attendance.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/today_route.dart';
import 'package:sfa_mobile/core/models/visit.dart';

void main() {
  test('Outlet membaca field native SFA', () {
    final outlet = Outlet.fromJson({
      'name': 'CUST-0001',
      'customer_name': 'Toko Makmur',
      'territory': 'Area A',
      'custom_sfa_latitude': -6.2,
      'custom_sfa_longitude': 106.8,
      'custom_sfa_visit_frequency': 'Weekly',
      'sales_person': 'SP-1',
    });
    expect(outlet.customerName, 'Toko Makmur');
    expect(outlet.hasCoordinates, isTrue);
    expect(outlet.latitude, -6.2);
    expect(outlet.visitFrequency, 'Weekly');
    expect(outlet.salesPerson, 'SP-1');
  });

  test('TodayRoute mendeteksi route plan dan status stop', () {
    final route = TodayRoute.fromJson({
      'route_plan': {
        'name': 'RP-0001',
        'week_of_month': 2,
        'total_outlets': 1,
      },
      'date': '2026-01-05',
      'stops': [
        {
          'name': 'ROW-1',
          'customer': 'CUST-0001',
          'customer_name': 'Toko Makmur',
          'sequence': 1,
          'distance_from_prev_km': 1.25,
          'visit': {
            'name': 'SV-0001',
            'status': 'Checked In',
          },
        },
      ],
    });
    expect(route.hasPlan, isTrue);
    expect(route.routePlan?.weekOfMonth, 2);
    expect(route.stops.single.hasActiveVisit, isTrue);
    expect(route.stops.single.hasCompletedVisit, isFalse);
    expect(route.stops.single.distanceFromPrevKm, 1.25);
  });

  test('TodayRoute tanpa route plan', () {
    final route = TodayRoute.fromJson({'route_plan': null, 'stops': []});
    expect(route.hasPlan, isFalse);
    expect(route.stops, isEmpty);
  });

  test('Visit menentukan status check-in dan selesai', () {
    final checkedIn = Visit.fromJson({'name': 'SV-1', 'status': 'Checked In'});
    final completed = Visit.fromJson({
      'name': 'SV-2',
      'status': 'Completed',
      'has_order': 1,
      'duration_minutes': 25,
    });
    expect(checkedIn.isCheckedIn, isTrue);
    expect(checkedIn.isCompleted, isFalse);
    expect(completed.isCompleted, isTrue);
    expect(completed.hasOrder, isTrue);
    expect(completed.durationMinutes, 25);
  });

  test('AttendanceStatus membaca employee map dan last_log', () {
    final status = AttendanceStatus.fromJson({
      'clocked_in': 1,
      'employee': {'name': 'HR-EMP-00001', 'employee_name': 'Budi'},
      'last_log': {
        'name': 'HR-EMP-00001',
        'log_type': 'IN',
        'time': '2026-01-05 08:00:00',
        'device_id': 'dev-1',
        'custom_sfa_outside_radius': 1,
      },
    });
    expect(status.clockedIn, isTrue);
    expect(status.employee, 'HR-EMP-00001');
    expect(status.lastLog?.isIn, isTrue);
    expect(status.lastLog?.deviceId, 'dev-1');
    expect(status.lastLog?.outsideRadius, isTrue);
  });

  test('SfaConfig membaca setting peta, radius dan alasan no-order', () {
    final config = SfaConfig.fromJson({
      'settings': {
        'map_provider': 'Google',
        'google_mobile_api_key': 'key-123',
        'max_checkin_distance_meters': 150,
        'mock_location_action': 'Block',
        'visit_no_order_reasons': 'Toko Tutup\nTidak Ada Dana\nLainnya',
      },
      'server_time': '2026-01-05 10:00:00',
    });
    expect(config.isGoogleMap, isTrue);
    expect(config.googleMobileApiKey, 'key-123');
    expect(config.maxCheckinDistanceMeters, 150);
    expect(config.mockLocationAction, 'block');
    expect(config.visitNoOrderReasons, ['Toko Tutup', 'Tidak Ada Dana', 'Lainnya']);
  });
}
