import '../../core/http/api_client.dart';
import '../maintenance/maintenance_models.dart';
import 'inventory_models.dart';

class InventoryApi {
  final ApiClient _http;
  InventoryApi(this._http);

  Future<PagedResult<ProductoDto>> listProductos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (bajoMinimo == true) 'bajoMinimo': 'true',
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/productos?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<ProductoDto>(
      items: raw
          .map((e) => ProductoDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'pageSize': '$pageSize',
      if (bajoMinimo == true) 'bajoMinimo': 'true',
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final query = Uri(queryParameters: qp).query;
    final body = await _http.get('/api/repuestos?$query');
    final raw = (body['data'] as List?) ?? const [];
    return PagedResult<RepuestoDto>(
      items: raw
          .map((e) => RepuestoDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      page: (body['page'] as num?)?.toInt() ?? page,
      pageSize: (body['pageSize'] as num?)?.toInt() ?? pageSize,
      total: (body['total'] as num?)?.toInt() ?? 0,
    );
  }
}