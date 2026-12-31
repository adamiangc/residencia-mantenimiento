class PagedResult<T> {
  final List<T> items;
  final int page;
  final int pageSize;
  final int total;

  const PagedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  bool get hasMore => page * pageSize < total;
}

/// Convierte 0/1 (SQLite) o bool (JSON) a bool. Evita el fallo de
/// `as bool` cuando el sync serializa columnas INTEGER.
bool _asBool(dynamic v) {
  if (v is bool) return v;
  if (v is int) return v != 0;
  return false;
}

class MantenimientoDto {
  final String uuid;
  final String ubicacionUuid;
  final String descripcion;
  final String? fecha;
  final String? fechaProgramada;
  final String? tecnico;
  final bool urgente;
  final String estado;
  final String tipo;
  final String? categoria;
  final String? recordatorioUuid;
  final String? finalizadoDesde;
  final String? motivoRechazo;
  final String? pausadoHasta;
  final String fechaCreacion;
  final String fechaModificacion;

  const MantenimientoDto({
    required this.uuid,
    required this.ubicacionUuid,
    required this.descripcion,
    required this.fecha,
    required this.fechaProgramada,
    required this.tecnico,
    required this.urgente,
    required this.estado,
    required this.tipo,
    required this.categoria,
    required this.recordatorioUuid,
    required this.finalizadoDesde,
    required this.motivoRechazo,
    required this.pausadoHasta,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory MantenimientoDto.fromJson(Map<String, dynamic> j) => MantenimientoDto(
    uuid: (j['uuid'] ?? '') as String,
    ubicacionUuid: (j['ubicacionUuid'] ?? '') as String,
    descripcion: (j['descripcion'] ?? '') as String,
    fecha: j['fecha'] as String?,
    fechaProgramada: j['fechaProgramada'] as String?,
    tecnico: j['tecnico'] as String?,
    urgente: _asBool(j['urgente']),
    estado: (j['estado'] ?? '') as String,
    tipo: (j['tipo'] ?? '') as String,
    categoria: j['categoria'] as String?,
    recordatorioUuid: j['recordatorioUuid'] as String?,
    finalizadoDesde: j['finalizadoDesde'] as String?,
    motivoRechazo: j['motivoRechazo'] as String?,
    pausadoHasta: j['pausadoHasta'] as String?,
    fechaCreacion: (j['fechaCreacion'] ?? '') as String,
    fechaModificacion: (j['fechaModificacion'] ?? '') as String,
  );
}
