import '../../core/http/api_client.dart';
import '../maintenance/maintenance_models.dart';
import 'punto_muestreo_models.dart';

class PuntoMuestreoApi {
  final ApiClient _http;
  PuntoMuestreoApi(this._http);

  Future<PagedResult<PuntoMuestreoDto>> list({
    int page = 1,
    int pageSize = 200,
    String? search,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/puntos-muestreo?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<PuntoMuestreoDto>(
      items: raw
          .map((e) =>
              PuntoMuestreoDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }
}