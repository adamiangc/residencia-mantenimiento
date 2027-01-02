class PuntoMuestreoDto {
  final String uuid;
  final String nombre;
  final String fechaCreacion;
  final String fechaModificacion;

  const PuntoMuestreoDto({
    required this.uuid,
    required this.nombre,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory PuntoMuestreoDto.fromJson(Map<String, dynamic> j) => PuntoMuestreoDto(
    uuid: (j['uuid'] ?? j['Uuid'] ?? '') as String,
    nombre: (j['nombre'] ?? j['Nombre'] ?? '') as String,
    fechaCreacion: (j['fechaCreacion'] ?? j['fechaCreacion'] ?? '') as String,
    fechaModificacion:
        (j['fechaModificacion'] ?? j['fechaModificacion'] ?? '') as String,
  );
}
