bool _asBool(dynamic v) {
  if (v is bool) return v;
  if (v is int) return v != 0;
  return false;
}

class ProductoDto {
  final String uuid;
  final String codigo;
  final String descripcion;
  final int stock;
  final int minimo;
  final bool bajoMinimo;
  final String fechaCreacion;
  final String fechaModificacion;

  const ProductoDto({
    required this.uuid,
    required this.codigo,
    required this.descripcion,
    required this.stock,
    required this.minimo,
    required this.bajoMinimo,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory ProductoDto.fromJson(Map<String, dynamic> j) => ProductoDto(
    uuid: (j['uuid'] ?? '') as String,
    codigo: (j['codigo'] ?? '') as String,
    descripcion: (j['descripcion'] ?? '') as String,
    stock: (j['stock'] as num?)?.toInt() ?? 0,
    minimo: (j['minimo'] as num?)?.toInt() ?? 0,
    bajoMinimo: _asBool(j['bajoMinimo']),
    fechaCreacion: (j['fechaCreacion'] ?? '') as String,
    fechaModificacion: (j['fechaModificacion'] ?? '') as String,
  );
}

class RepuestoDto {
  final String uuid;
  final String codigo;
  final String nombre;
  final int stock;
  final int minimo;
  final bool bajoMinimo;
  final String fechaCreacion;
  final String fechaModificacion;

  const RepuestoDto({
    required this.uuid,
    required this.codigo,
    required this.nombre,
    required this.stock,
    required this.minimo,
    required this.bajoMinimo,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory RepuestoDto.fromJson(Map<String, dynamic> j) => RepuestoDto(
    uuid: (j['uuid'] ?? '') as String,
    codigo: (j['codigo'] ?? '') as String,
    nombre: (j['nombre'] ?? '') as String,
    stock: (j['stock'] as num?)?.toInt() ?? 0,
    minimo: (j['minimo'] as num?)?.toInt() ?? 0,
    bajoMinimo: (j['bajoMinimo'] ?? false) as bool,
    fechaCreacion: (j['fechaCreacion'] ?? '') as String,
    fechaModificacion: (j['fechaModificacion'] ?? '') as String,
  );
}
