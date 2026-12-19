import '../../core/http/api_client.dart';
import '../maintenance/maintenance_models.dart';
import 'ppcl_models.dart';

class PpclApi {
  final ApiClient _http;
  PpclApi(this._http);

  /// GET /api/ppcl/{tabla}?mes=yyyy-MM&page=&pageSize=
  Future<PagedResult<PpclRecordDto>> listByTabla(
    String slug, {
    String? mes,
    int page = 1,
    int pageSize = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (mes != null && mes.isNotEmpty) 'mes': mes,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/ppcl/$slug?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<PpclRecordDto>(
      items: raw
          .map((e) =>
              PpclRecordDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }

  /// GET /api/ppcl/mes/{mes} → todas las tablas del mes.
  Future<PpclMesAgregado> getMes(String mes) {
    return _http.getData<PpclMesAgregado>(
      '/api/ppcl/mes/$mes',
      parse: (data) =>
          PpclMesAgregado.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<PpclRecordDto> getByUuid(String slug, String uuid) {
    return _http.getData<PpclRecordDto>(
      '/api/ppcl/$slug/$uuid',
      parse: (data) =>
          PpclRecordDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }
}