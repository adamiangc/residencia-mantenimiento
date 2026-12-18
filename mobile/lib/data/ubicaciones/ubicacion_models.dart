class UbicacionDto {
  final String uuid;
  final String nombre;
  final String? planta;
  final String? tipo;
  final String? semaforo;
  final String fechaCreacion;
  final String fechaModificacion;

  const UbicacionDto({
    required this.uuid,
    required this.nombre,
    required this.planta,
    required this.tipo,
    required this.semaforo,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory UbicacionDto.fromJson(Map<String, dynamic> j) => UbicacionDto(
        uuid: (j['uuid'] ?? '') as String,
        nombre: (j['nombre'] ?? '') as String,
        planta: j['planta'] as String?,
        tipo: j['tipo'] as String?,
        semaforo: j['semaforo'] as String?,
        fechaCreacion: (j['fechaCreacion'] ?? '') as String,
        fechaModificacion: (j['fechaModificacion'] ?? '') as String,
      );
}