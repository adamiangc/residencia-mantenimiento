import '../../core/config/api_config.dart';
import '../../core/http/api_client.dart';
import 'sync_models.dart';

/// Cliente especializado para `POST /api/sync`.
class SyncClient {
  final ApiClient _http;

  SyncClient({ApiClient? http}) : _http = http ?? ApiClient();

  Future<SyncResponse> post({
    required String token,
    required SyncRequest request,
  }) async {
    final json = await _http.post(
      '/api/sync',
      token: token,
      body: request.toJson(),
      timeout: ApiConfig.syncTimeout,
    );

    // El backend envuelve la respuesta en `ApiResult<SyncResponse>`:
    // { ok: true, data: { serverTime, pro, ppcl, conflictos } }
    final data = (json['data'] as Map).cast<String, dynamic>();
    return SyncResponse.fromJson(data);
  }

  void close() => _http.close();
}