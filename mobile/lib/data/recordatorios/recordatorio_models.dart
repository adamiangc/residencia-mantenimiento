bool _asBool(dynamic v) {
  if (v is bool) return v;
  if (v is int) return v != 0;
  return false;
}

class RecordatorioDto {
  final String uuid;
  final String? fecha;
  final String ubicacionUuid;
  final String? tipo;
  final String? periodicidad;
  final String? descripcion;
  final bool activo;
  final String? pausadoHasta;
  final String fechaCreacion;
  final String fechaModificacion;

  const RecordatorioDto({
    required this.uuid,
    required this.fecha,
    required this.ubicacionUuid,
    required this.tipo,
    required this.periodicidad,
    required this.descripcion,
    required this.activo,
    required this.pausadoHasta,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory RecordatorioDto.fromJson(Map<String, dynamic> j) => RecordatorioDto(
    uuid: (j['uuid'] ?? '') as String,
    fecha: j['fecha'] as String?,
    ubicacionUuid: (j['ubicacionUuid'] ?? '') as String,
    tipo: j['tipo'] as String?,
    periodicidad: j['periodicidad'] as String?,
    descripcion: j['descripcion'] as String?,
    activo: _asBool(j['activo']),
    pausadoHasta: j['pausadoHasta'] as String?,
    fechaCreacion: (j['fechaCreacion'] ?? '') as String,
    fechaModificacion: (j['fechaModificacion'] ?? '') as String,
  );
}
