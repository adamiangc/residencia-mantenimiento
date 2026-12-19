import '../../core/http/api_client.dart';
import '../maintenance/maintenance_models.dart';
import 'nota_models.dart';

class NotaApi {
  final ApiClient _http;
  NotaApi(this._http);

  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (completada != null) 'completada': completada ? 'true' : 'false',
      if (prioridad != null && prioridad.isNotEmpty) 'prioridad': prioridad,
      if (ubicacionUuid != null && ubicacionUuid.isNotEmpty)
        'ubicacionUuid': ubicacionUuid,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/notas?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<NotaDto>(
      items: raw
          .map((e) => NotaDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<NotaDto> getByUuid(String uuid) {
    return _http.getData<NotaDto>(
      '/api/notas/$uuid',
      parse: (data) =>
          NotaDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<NotaDto> create({
    required String titulo,
    String? descripcion,
    String? fecha,
    String? hora,
    required String prioridad,
    String? ubicacionUuid,
  }) {
    return _http.postData<NotaDto>(
      '/api/notas',
      body: {
        'titulo': titulo,
        'descripcion': descripcion,
        'fecha': fecha,
        'hora': hora,
        'prioridad': prioridad,
        'ubicacionUuid': ubicacionUuid,
      },
      parse: (data) =>
          NotaDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<NotaDto> update(
    String uuid, {
    required String titulo,
    String? descripcion,
    String? fecha,
    String? hora,
    required String prioridad,
    String? ubicacionUuid,
    required bool completada,
    String? pausadoHasta,
  }) {
    return _http.putData<NotaDto>(
      '/api/notas/$uuid',
      body: {
        'titulo': titulo,
        'descripcion': descripcion,
        'fecha': fecha,
        'hora': hora,
        'prioridad': prioridad,
        'ubicacionUuid': ubicacionUuid,
        'completada': completada,
        'pausadoHasta': pausadoHasta,
      },
      parse: (data) =>
          NotaDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<NotaDto> completar(String uuid, bool completada) {
    return _http.postData<NotaDto>(
      '/api/notas/$uuid/completar',
      body: {'completada': completada},
      parse: (data) =>
          NotaDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }
}