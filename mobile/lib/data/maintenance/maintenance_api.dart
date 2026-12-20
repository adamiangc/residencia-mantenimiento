import '../../core/http/api_client.dart';
import 'maintenance_models.dart';

class MaintenanceApi {
  final ApiClient _http;
  MaintenanceApi(ApiClient http) : _http = http;

  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (estado != null && estado.isNotEmpty) 'estado': estado,
      if (fechaInicio != null && fechaInicio.isNotEmpty)
        'fechaInicio': fechaInicio,
      if (fechaFin != null && fechaFin.isNotEmpty) 'fechaFin': fechaFin,
      if (tecnico != null && tecnico.isNotEmpty) 'tecnico': tecnico,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/mantenimientos?$query');
    final rawItems = (body['data'] as List?) ?? const [];
    return PagedResult<MantenimientoDto>(
      items: rawItems
          .map((e) =>
              MantenimientoDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<MantenimientoDto> getByUuid(String uuid) {
    return _http.getData<MantenimientoDto>(
      '/api/mantenimientos/$uuid',
      parse: (data) =>
          MantenimientoDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<MantenimientoDto> create({
    required String ubicacionUuid,
    required String descripcion,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
  }) {
    return _http.postData<MantenimientoDto>(
      '/api/mantenimientos',
      body: {
        'ubicacionUuid': ubicacionUuid,
        'descripcion': descripcion,
        'tipo': tipo,
        'fecha': fecha,
        'fechaProgramada': fechaProgramada,
        'tecnico': tecnico,
        'urgente': urgente,
        'categoria': categoria,
        'recordatorioUuid': recordatorioUuid,
      },
      parse: (data) =>
          MantenimientoDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<MantenimientoDto> update(
    String uuid, {
    required String ubicacionUuid,
    required String descripcion,
    required String estado,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
    String? pausadoHasta,
  }) {
    return _http.putData<MantenimientoDto>(
      '/api/mantenimientos/$uuid',
      body: {
        'ubicacionUuid': ubicacionUuid,
        'descripcion': descripcion,
        'estado': estado,
        'tipo': tipo,
        'fecha': fecha,
        'fechaProgramada': fechaProgramada,
        'tecnico': tecnico,
        'urgente': urgente,
        'categoria': categoria,
        'recordatorioUuid': recordatorioUuid,
        'pausadoHasta': pausadoHasta,
      },
      parse: (data) =>
          MantenimientoDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<MantenimientoDto> finalizar(
    String uuid, {
    String finalizadoDesde = 'Movil',
  }) {
    return _http.postData<MantenimientoDto>(
      '/api/mantenimientos/$uuid/finalizar',
      body: {'finalizadoDesde': finalizadoDesde},
      parse: (data) =>
          MantenimientoDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }

  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) {
    return _http.postData<MantenimientoDto>(
      '/api/mantenimientos/$uuid/rechazar',
      body: {'motivoRechazo': motivoRechazo},
      parse: (data) =>
          MantenimientoDto.fromJson((data as Map).cast<String, dynamic>()),
    );
  }
}