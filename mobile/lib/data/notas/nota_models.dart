bool _asBool(dynamic v) {
  if (v is bool) return v;
  if (v is int) return v != 0;
  return false;
}

class NotaDto {
  final String uuid;
  final String titulo;
  final String? descripcion;
  final String? fecha;
  final String? hora;
  final String prioridad; // "baja" | "media" | "alta"
  final String? ubicacionUuid;
  final bool completada;
  final String? pausadoHasta;
  final String fechaCreacion;
  final String fechaModificacion;

  const NotaDto({
    required this.uuid,
    required this.titulo,
    required this.descripcion,
    required this.fecha,
    required this.hora,
    required this.prioridad,
    required this.ubicacionUuid,
    required this.completada,
    required this.pausadoHasta,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory NotaDto.fromJson(Map<String, dynamic> j) => NotaDto(
    uuid: (j['uuid'] ?? '') as String,
    titulo: (j['titulo'] ?? '') as String,
    descripcion: j['descripcion'] as String?,
    fecha: j['fecha'] as String?,
    hora: j['hora'] as String?,
    prioridad: (j['prioridad'] ?? 'media') as String,
    ubicacionUuid: j['ubicacionUuid'] as String?,
    completada: _asBool(j['completada']),
    pausadoHasta: j['pausadoHasta'] as String?,
    fechaCreacion: (j['fechaCreacion'] ?? '') as String,
    fechaModificacion: (j['fechaModificacion'] ?? '') as String,
  );
}
