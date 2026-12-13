class DashboardData {
  final String generadoUtc;
  final DashboardMantenimientos mantenimientos;
  final DashboardInventario inventario;
  final DashboardRecordatorios recordatorios;
  final DashboardPpcl ppcl;

  const DashboardData({
    required this.generadoUtc,
    required this.mantenimientos,
    required this.inventario,
    required this.recordatorios,
    required this.ppcl,
  });

  factory DashboardData.fromJson(Map<String, dynamic> j) => DashboardData(
        generadoUtc: (j['generadoUtc'] ?? '') as String,
        mantenimientos: DashboardMantenimientos.fromJson(
            (j['mantenimientos'] as Map).cast<String, dynamic>()),
        inventario: DashboardInventario.fromJson(
            (j['inventario'] as Map).cast<String, dynamic>()),
        recordatorios: DashboardRecordatorios.fromJson(
            (j['recordatorios'] as Map).cast<String, dynamic>()),
        ppcl: DashboardPpcl.fromJson(
            (j['ppcl'] as Map).cast<String, dynamic>()),
      );
}

class DashboardMantenimientos {
  final int total;
  final int pendientes;
  final int enCurso;
  final int finalizados;
  final int urgentes;
  final int vencidos;
  final int proximos7Dias;
  final List<MantenimientoResumen> proximos;

  const DashboardMantenimientos({
    required this.total,
    required this.pendientes,
    required this.enCurso,
    required this.finalizados,
    required this.urgentes,
    required this.vencidos,
    required this.proximos7Dias,
    required this.proximos,
  });

  factory DashboardMantenimientos.fromJson(Map<String, dynamic> j) =>
      DashboardMantenimientos(
        total: (j['total'] as num?)?.toInt() ?? 0,
        pendientes: (j['pendientes'] as num?)?.toInt() ?? 0,
        enCurso: (j['enCurso'] as num?)?.toInt() ?? 0,
        finalizados: (j['finalizados'] as num?)?.toInt() ?? 0,
        urgentes: (j['urgentes'] as num?)?.toInt() ?? 0,
        vencidos: (j['vencidos'] as num?)?.toInt() ?? 0,
        proximos7Dias: (j['proximos7Dias'] as num?)?.toInt() ?? 0,
        proximos: ((j['proximos'] as List?) ?? const [])
            .map((e) => MantenimientoResumen.fromJson(
                (e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class MantenimientoResumen {
  final String uuid;
  final String descripcion;
  final String? ubicacionNombre;
  final String? fechaProgramada;
  final String estado;
  final bool urgente;
  final String tipo;

  const MantenimientoResumen({
    required this.uuid,
    required this.descripcion,
    required this.ubicacionNombre,
    required this.fechaProgramada,
    required this.estado,
    required this.urgente,
    required this.tipo,
  });

  factory MantenimientoResumen.fromJson(Map<String, dynamic> j) =>
      MantenimientoResumen(
        uuid: (j['uuid'] ?? '') as String,
        descripcion: (j['descripcion'] ?? '') as String,
        ubicacionNombre: j['ubicacionNombre'] as String?,
        fechaProgramada: j['fechaProgramada'] as String?,
        estado: (j['estado'] ?? '') as String,
        urgente: (j['urgente'] ?? false) as bool,
        tipo: (j['tipo'] ?? '') as String,
      );
}

class DashboardInventario {
  final int productosBajoMinimo;
  final int repuestosBajoMinimo;
  final List<InventarioAlerta> alertas;

  const DashboardInventario({
    required this.productosBajoMinimo,
    required this.repuestosBajoMinimo,
    required this.alertas,
  });

  factory DashboardInventario.fromJson(Map<String, dynamic> j) =>
      DashboardInventario(
        productosBajoMinimo: (j['productosBajoMinimo'] as num?)?.toInt() ?? 0,
        repuestosBajoMinimo: (j['repuestosBajoMinimo'] as num?)?.toInt() ?? 0,
        alertas: ((j['alertas'] as List?) ?? const [])
            .map((e) =>
                InventarioAlerta.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class InventarioAlerta {
  final String tipo; // "Producto" | "Repuesto"
  final String codigo;
  final String descripcion;
  final int stock;
  final int minimo;

  const InventarioAlerta({
    required this.tipo,
    required this.codigo,
    required this.descripcion,
    required this.stock,
    required this.minimo,
  });

  factory InventarioAlerta.fromJson(Map<String, dynamic> j) => InventarioAlerta(
        tipo: (j['tipo'] ?? '') as String,
        codigo: (j['codigo'] ?? '') as String,
        descripcion: (j['descripcion'] ?? '') as String,
        stock: (j['stock'] as num?)?.toInt() ?? 0,
        minimo: (j['minimo'] as num?)?.toInt() ?? 0,
      );
}

class DashboardRecordatorios {
  final int activos;
  final int proximos7Dias;
  final List<RecordatorioResumen> proximos;

  const DashboardRecordatorios({
    required this.activos,
    required this.proximos7Dias,
    required this.proximos,
  });

  factory DashboardRecordatorios.fromJson(Map<String, dynamic> j) =>
      DashboardRecordatorios(
        activos: (j['activos'] as num?)?.toInt() ?? 0,
        proximos7Dias: (j['proximos7Dias'] as num?)?.toInt() ?? 0,
        proximos: ((j['proximos'] as List?) ?? const [])
            .map((e) => RecordatorioResumen.fromJson(
                (e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class RecordatorioResumen {
  final String uuid;
  final String? fecha;
  final String? descripcion;
  final String? periodicidad;
  final String? tipo;

  const RecordatorioResumen({
    required this.uuid,
    required this.fecha,
    required this.descripcion,
    required this.periodicidad,
    required this.tipo,
  });

  factory RecordatorioResumen.fromJson(Map<String, dynamic> j) =>
      RecordatorioResumen(
        uuid: (j['uuid'] ?? '') as String,
        fecha: j['fecha'] as String?,
        descripcion: j['descripcion'] as String?,
        periodicidad: j['periodicidad'] as String?,
        tipo: j['tipo'] as String?,
      );
}

class DashboardPpcl {
  final String mes;
  final int totalRegistros;
  final Map<String, int> porTabla;

  const DashboardPpcl({
    required this.mes,
    required this.totalRegistros,
    required this.porTabla,
  });

  factory DashboardPpcl.fromJson(Map<String, dynamic> j) => DashboardPpcl(
        mes: (j['mes'] ?? '') as String,
        totalRegistros: (j['totalRegistros'] as num?)?.toInt() ?? 0,
        porTabla: ((j['porTabla'] as Map?) ?? const {})
            .map((k, v) => MapEntry(k as String, (v as num).toInt())),
      );
}