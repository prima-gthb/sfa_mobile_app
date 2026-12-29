import '../../core/models/supervision.dart';
import '../../core/network/sfa_api.dart';

class SupervisionRepository {
  SupervisionRepository(this._api);

  final SfaApi _api;

  Future<SupervisionSummary> summary({String period = 'today', String? salesPerson}) =>
      _api.supervisionSummary(period: period, salesPerson: salesPerson);

  Future<SupervisionTeam> team() => _api.supervisionTeam();

  Future<SupervisionCalls> calls({String period = 'today', String? salesPerson}) =>
      _api.supervisionCalls(period: period, salesPerson: salesPerson);

  Future<List<SupervisionVisit>> visits({
    String period = 'today',
    String? salesPerson,
    int limit = 200,
  }) =>
      _api.supervisionVisits(
        period: period,
        salesPerson: salesPerson,
        limit: limit,
      );

  Future<SupervisionRoutes> routes({String period = 'today', String? salesPerson}) =>
      _api.supervisionRoutes(period: period, salesPerson: salesPerson);

  Future<SupervisionAlertResult> alerts({String period = 'today', String? salesPerson}) =>
      _api.supervisionAlerts(period: period, salesPerson: salesPerson);

  Future<SupervisionLocation> location({String? date, String? salesPerson}) =>
      _api.supervisionLocation(date: date, salesPerson: salesPerson);
}
