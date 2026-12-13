import '../../core/http/api_client.dart';
import 'dashboard_models.dart';

class DashboardApi {
  final ApiClient _http;
  DashboardApi(ApiClient http) : _http = http;

  Future<DashboardData> fetch() {
    return _http.getData<DashboardData>(
      '/api/dashboard',
      parse: (data) =>
          DashboardData.fromJson((data as Map).cast<String, dynamic>()),
    );
  }
}