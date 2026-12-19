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
        uuid: (j['uuid'] ?? '') as String,
        nombre: (j['nombre'] ?? '') as String,
        fechaCreacion: (j['fechaCreacion'] ?? '') as String,
        fechaModificacion: (j['fechaModificacion'] ?? '') as String,
      );
}