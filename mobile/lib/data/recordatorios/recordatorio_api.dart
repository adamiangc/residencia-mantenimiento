import '../../core/http/api_client.dart';
import '../maintenance/maintenance_models.dart';
import 'recordatorio_models.dart';

class RecordatorioApi {
  final ApiClient _http;
  RecordatorioApi(this._http);

  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (activo != null) 'activo': activo ? 'true' : 'false',
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/recordatorios?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<RecordatorioDto>(
      items: raw
          .map((e) =>
              RecordatorioDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }
}