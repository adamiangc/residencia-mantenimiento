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
    if (datosRaw is Map) {
      // Shape de /api/ppcl/{slug}: datos ya viene anidado con claves PascalCase.
      return PpclRecordDto(
        uuid: (j['uuid'] ?? '') as String,
        datos: datosRaw.cast<String, dynamic>(),
        fechaCreacion: (j['fechaCreacion'] ?? '') as String,
        fechaModificacion: (j['fechaModificacion'] ?? '') as String,
      );
    }
    // Shape de /api/sync: campos planos (camelCase o PascalCase).
    const meta = {
      'entidad',
      'Entidad',
      'uuid',
      'Uuid',
      'serverSeq',
      'ServerSeq',
      'isDeleted',
      'IsDeleted',
      'fechaSincronizacion',
      'FechaSincronizacion',
      'fechaCreacion',
      'FechaCreacion',
      'fechaModificacion',
      'FechaModificacion',
      'deletedAt',
      'DeletedAt',
      'creadoPor',
      'CreadoPor',
      'modificadoPor',
      'ModificadoPor',
    };
    final datos = <String, dynamic>{};
    j.forEach((k, v) {
      if (meta.contains(k)) return;
      final pascal = k.isEmpty ? k : '${k[0].toUpperCase()}${k.substring(1)}';
      datos[pascal] = v;
    });
    return PpclRecordDto(
      uuid: (j['uuid'] ?? j['Uuid'] ?? '') as String,
      datos: datos,
      fechaCreacion: (j['fechaCreacion'] ?? j['FechaCreacion'] ?? '') as String,
      fechaModificacion:
          (j['fechaModificacion'] ?? j['FechaModificacion'] ?? '') as String,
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
          .map(
            (e) => PpclRecordDto.fromJson((e as Map).cast<String, dynamic>()),
          )
          .toList();
      map[k.toString()] = list;
    });
    return PpclMesAgregado(mes: (j['mes'] ?? '') as String, porTabla: map);
  }
}

class PpclTabla {
  final String slug;
  final String label;
  final String entidad;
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
  PpclTabla(slug: 'turbidez', label: 'Turbidez', entidad: 'PpclTurbidez'),
  PpclTabla(slug: 'cloro-ph', label: 'Cloro/PH', entidad: 'PpclCloroPh'),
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
  PpclTabla(slug: 'incendios', label: 'Incendios', entidad: 'PpclIncendios'),
];

// --- 7.8b: campos por tabla para el formulario dinámico ---

enum PpclFieldType { text, number, date, dropdown }

class PpclFieldSpec {
  final String key;
  final String label;
  final PpclFieldType type;
  final bool required;

  /// Solo para `dropdown`: clave lógica del catálogo que carga el form.
  /// Actualmente soportado: `puntos-muestreo`.
  final String? optionsKey;

  const PpclFieldSpec({
    required this.key,
    required this.label,
    required this.type,
    this.required = false,
    this.optionsKey,
  });
}

/// Campos comunes a las 9 tablas PPCL (todos NOT NULL en BD en algún caso):
/// - PuntoMuestreoUuid: NOT NULL en las 9 tablas → requerido, ahora dropdown
/// - Estado / Observaciones / Medidas / Firma: nullable
const _commonMeta = <PpclFieldSpec>[
  PpclFieldSpec(
    key: 'PuntoMuestreoUuid',
    label: 'Punto de muestreo',
    type: PpclFieldType.dropdown,
    required: true,
    optionsKey: 'puntos-muestreo',
  ),
  PpclFieldSpec(key: 'Estado', label: 'Estado', type: PpclFieldType.text),
  PpclFieldSpec(
    key: 'Observaciones',
    label: 'Observaciones',
    type: PpclFieldType.text,
  ),
  PpclFieldSpec(key: 'Medidas', label: 'Medidas', type: PpclFieldType.text),
  PpclFieldSpec(key: 'Firma', label: 'Firma', type: PpclFieldType.text),
];

const ppclFieldsBySlug = <String, List<PpclFieldSpec>>{
  'puntos-terminales': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(
      key: 'TFria',
      label: 'T. fría (°C)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'TCal',
      label: 'T. caliente (°C)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'Cloro',
      label: 'Cloro (mg/L)',
      type: PpclFieldType.number,
    ),
    ..._commonMeta,
  ],
  'apertura-semanal': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(key: 'Semana', label: 'Semana', type: PpclFieldType.number),
    PpclFieldSpec(
      key: 'PuntosAbiertos',
      label: 'Puntos abiertos',
      type: PpclFieldType.text,
    ),
    ..._commonMeta,
  ],
  'purga-acumulador': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(key: 'Semana', label: 'Semana', type: PpclFieldType.number),
    ..._commonMeta,
  ],
  'turbidez': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(key: 'Semana', label: 'Semana', type: PpclFieldType.number),
    PpclFieldSpec(
      key: 'TurbidezFria',
      label: 'Turbidez fría (NTU)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'TurbidezCal',
      label: 'Turbidez caliente (NTU)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'PuntoRevisado',
      label: 'Punto revisado',
      type: PpclFieldType.text,
    ),
    ..._commonMeta,
  ],
  'cloro-ph': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(
      key: 'Cloro',
      label: 'Cloro (mg/L)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(key: 'Ph', label: 'pH', type: PpclFieldType.number),
    PpclFieldSpec(
      key: 'PuntoRevisado',
      label: 'Punto revisado',
      type: PpclFieldType.text,
    ),
    ..._commonMeta,
  ],
  'purga-mensual': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    ..._commonMeta,
  ],
  'depositos-afch': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(key: 'Semana', label: 'Semana', type: PpclFieldType.number),
    PpclFieldSpec(
      key: 'Temperatura',
      label: 'Temperatura (°C)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(key: 'Deposito', label: 'Depósito', type: PpclFieldType.text),
    ..._commonMeta,
  ],
  'acumulador-retorno': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(
      key: 'Acumulador',
      label: 'Acumulador (°C)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'Retorno',
      label: 'Retorno (°C)',
      type: PpclFieldType.number,
    ),
    ..._commonMeta,
  ],
  'incendios': [
    PpclFieldSpec(
      key: 'Fecha',
      label: 'Fecha',
      type: PpclFieldType.date,
      required: true,
    ),
    PpclFieldSpec(
      key: 'Temperatura',
      label: 'Temperatura (°C)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(
      key: 'Cloro',
      label: 'Cloro (mg/L)',
      type: PpclFieldType.number,
    ),
    PpclFieldSpec(key: 'Ph', label: 'pH', type: PpclFieldType.number),
    ..._commonMeta,
  ],
};
