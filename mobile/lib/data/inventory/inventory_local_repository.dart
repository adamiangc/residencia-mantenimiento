// mobile/lib/data/inventory/inventory_local_repository.dart
import '../local/drift_sync_store.dart';
import '../maintenance/maintenance_models.dart';
import 'inventory_models.dart';

/// Repositorio offline-first de Inventario (Productos y Repuestos) sobre Drift.
///
/// En móvil el inventario es de solo lectura: se gestiona en el PC y baja por
/// /api/sync. Se usa en InventoryScreen y, tras 7.18f, en AvisoController
/// para el stock crítico.
class InventoryLocalRepository {
  final DriftSyncStore _store;
  InventoryLocalRepository(this._store);

  static const _entidadProductos = 'Productos';
  static const _entidadRepuestos = 'Repuestos';

  Future<PagedResult<ProductoDto>> listProductos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async {
    final raw = await _store.queryByEntidad(_entidadProductos);
    var items = raw
        .map((j) =>
            _withComputedBajoMinimoProducto(ProductoDto.fromJson(j)))
        .toList();

    if (bajoMinimo == true) {
      items = items.where((p) => p.bajoMinimo).toList();
    }
    if (search != null && search.isNotEmpty) {
      final t = search.toLowerCase();
      items = items
          .where((p) =>
              p.codigo.toLowerCase().contains(t) ||
              p.descripcion.toLowerCase().contains(t))
          .toList();
    }

    items.sort((a, b) {
      final c = a.descripcion
          .toLowerCase()
          .compareTo(b.descripcion.toLowerCase());
      if (c != 0) return c;
      return a.uuid.compareTo(b.uuid);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <ProductoDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }

  Future<PagedResult<RepuestoDto>> listRepuestos({
    int page = 1,
    int pageSize = 20,
    bool? bajoMinimo,
    String? search,
  }) async {
    final raw = await _store.queryByEntidad(_entidadRepuestos);
    var items = raw
        .map((j) =>
            _withComputedBajoMinimoRepuesto(RepuestoDto.fromJson(j)))
        .toList();

    if (bajoMinimo == true) {
      items = items.where((r) => r.bajoMinimo).toList();
    }
    if (search != null && search.isNotEmpty) {
      final t = search.toLowerCase();
      items = items
          .where((r) =>
              r.codigo.toLowerCase().contains(t) ||
              r.nombre.toLowerCase().contains(t))
          .toList();
    }

    items.sort((a, b) {
      final c =
          a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      if (c != 0) return c;
      return a.uuid.compareTo(b.uuid);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <RepuestoDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }

  // El server calcula bajoMinimo = stock < minimo. Si el payload del sync no
  // lo trae, lo recalculamos aquí para que la UI (que muestra "Bajo mínimo")
  // y el filtro (bajoMinimo: true) sean consistentes.
  static ProductoDto _withComputedBajoMinimoProducto(ProductoDto p) {
    final computed = p.stock < p.minimo;
    if (p.bajoMinimo == computed) return p;
    return ProductoDto(
      uuid: p.uuid,
      codigo: p.codigo,
      descripcion: p.descripcion,
      stock: p.stock,
      minimo: p.minimo,
      bajoMinimo: computed,
      fechaCreacion: p.fechaCreacion,
      fechaModificacion: p.fechaModificacion,
    );
  }

  static RepuestoDto _withComputedBajoMinimoRepuesto(RepuestoDto r) {
    final computed = r.stock < r.minimo;
    if (r.bajoMinimo == computed) return r;
    return RepuestoDto(
      uuid: r.uuid,
      codigo: r.codigo,
      nombre: r.nombre,
      stock: r.stock,
      minimo: r.minimo,
      bajoMinimo: computed,
      fechaCreacion: r.fechaCreacion,
      fechaModificacion: r.fechaModificacion,
    );
  }
}