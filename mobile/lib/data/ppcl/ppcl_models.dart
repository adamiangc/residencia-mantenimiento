class PpclRecordDto {
  final String uuid;
  final Map<String, dynamic> datos;
  final String fechaCreacion;
  final String fechaModificacion;

  const PpclRecordDto({
    required this.uuid,
    required this.datos,
    required this.fechaCreacion,
    required this.fechaModificacion,
  });

  factory PpclRecordDto.fromJson(Map<String, dynamic> j) {
    final datosRaw = j['datos'];
    final datos = <String, dynamic>{};
    if (datosRaw is Map) {
      datos.addAll(datosRaw.cast<String, dynamic>());
    }
    return PpclRecordDto(
      uuid: (j['uuid'] ?? '') as String,
      datos: datos,
      fechaCreacion: (j['fechaCreacion'] ?? '') as String,
      fechaModificacion: (j['fechaModificacion'] ?? '') as String,
    );
  }
}

class PpclMesAgregado {
  final String mes;
  final Map<String, List<PpclRecordDto>> porTabla;

  const PpclMesAgregado({required this.mes, required this.porTabla});

  factory PpclMesAgregado.fromJson(Map<String, dynamic> j) {
    final raw = (j['porTabla'] as Map?) ?? const {};
    final map = <String, List<PpclRecordDto>>{};
    raw.forEach((k, v) {
      final list = ((v as List?) ?? const [])
          .map((e) =>
              PpclRecordDto.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
      map[k.toString()] = list;
    });
    return PpclMesAgregado(
      mes: (j['mes'] ?? '') as String,
      porTabla: map,
    );
  }
}

/// Metadatos de una tabla PPCL. Los slugs coinciden con `SlugToEntidad`
/// del `PpclController` del backend.
class PpclTabla {
  final String slug;
  final String label;
  final String entidad; // PascalCase, solo para debug/tests
  const PpclTabla({
    required this.slug,
    required this.label,
    required this.entidad,
  });
}

const ppclTablas = <PpclTabla>[
  PpclTabla(
    slug: 'puntos-terminales',
    label: 'Puntos terminales',
    entidad: 'PpclPuntosTerminales',
  ),
  PpclTabla(
    slug: 'apertura-semanal',
    label: 'Apertura semanal',
    entidad: 'PpclAperturaSemanal',
  ),
  PpclTabla(
    slug: 'purga-acumulador',
    label: 'Purga acumulador',
    entidad: 'PpclPurgaAcumulador',
  ),
  PpclTabla(
    slug: 'turbidez',
    label: 'Turbidez',
    entidad: 'PpclTurbidez',
  ),
  PpclTabla(
    slug: 'cloro-ph',
    label: 'Cloro/PH',
    entidad: 'PpclCloroPh',
  ),
  PpclTabla(
    slug: 'purga-mensual',
    label: 'Purga mensual',
    entidad: 'PpclPurgaMensual',
  ),
  PpclTabla(
    slug: 'depositos-afch',
    label: 'Depósitos AFCH',
    entidad: 'PpclDepositosAfch',
  ),
  PpclTabla(
    slug: 'acumulador-retorno',
    label: 'Acumulador retorno',
    entidad: 'PpclAcumuladorRetorno',
  ),
  PpclTabla(
    slug: 'incendios',
    label: 'Incendios',
    entidad: 'PpclIncendios',
  ),
];