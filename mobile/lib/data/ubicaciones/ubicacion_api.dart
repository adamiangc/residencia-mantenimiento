import '../../core/http/api_client.dart';
import 'ubicacion_models.dart';

class UbicacionApi {
  final ApiClient _http;
  UbicacionApi(this._http);

  /// GET /api/ubicaciones?page=1&pageSize=200 → lista completa (para dropdowns).
  Future<List<UbicacionDto>> list({int pageSize = 200}) async {
    final body = await _http.get('/api/ubicaciones?page=1&pageSize=$pageSize');
    final raw = (body['data'] as List?) ?? const [];
    return raw
        .map((e) =>
            UbicacionDto.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }
}