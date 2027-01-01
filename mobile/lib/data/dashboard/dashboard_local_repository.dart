import '../inventory/inventory_local_repository.dart';
import '../inventory/inventory_models.dart';
import '../maintenance/maintenance_local_repository.dart';
import '../maintenance/maintenance_models.dart';
import '../recordatorios/recordatorio_local_repository.dart';
import '../recordatorios/recordatorio_models.dart';
import '../ubicaciones/ubicacion_local_repository.dart';
import 'dashboard_models.dart';

/// Dashboard calculado 100% sobre Drift (offline-first).
///
/// Sustituye a `DashboardApi` en la pantalla de Home. Mismas métricas
/// (`DashboardData`) pero sin red.
///
/// La parte de PPCL devuelve 0 mientras no migremos PPCL a Drift (7.18h).
class DashboardLocalRepository {
  final MaintenanceLocalRepository mantenimientos;
  final RecordatorioLocalRepository recordatorios;
  final InventoryLocalRepository inventario;
  final UbicacionLocalRepository ubicaciones;

  DashboardLocalRepository({
    required this.mantenimientos,
    required this.recordatorios,
    required this.inventario,
    required this.ubicaciones,
  });

  Future<DashboardData> fetch() async {
    final now = DateTime.now();
    final sieteDias = now.add(const Duration(days: 7));

    // Fetch en paralelo (secuencial en el await, pero sin bloquear UI).
    final mants = await _allMantenimientos();
    final recs = await _allRecordatorios();
    final prods = await _allProductosBajoMin();
    final reps = await _allRepuestosBajoMin();
    final ubis = await ubicaciones.list();

    // ── Mantenimientos ─────────────────────────────────────
    var pendientes = 0, enCurso = 0, finalizados = 0;
    var urgentes = 0, vencidos = 0, proximos7 = 0;

    for (final m in mants) {
      switch (m.estado) {
        case 'Pendiente':
          pendientes++;
          break;
        case 'EnCurso':
          enCurso++;
          break;
        case 'Finalizado':
          finalizados++;
          break;
      }
      final activo = m.estado != 'Finalizado' && m.estado != 'Rechazado';
      if (activo) {
        if (m.urgente) urgentes++;
        final f = _parseDate(m.fechaProgramada);
        if (f != null) {
          if (f.isBefore(now)) {
            vencidos++;
          } else if (f.isBefore(sieteDias)) {
            proximos7++;
          }
        }
      }
    }

    // Próximos: los 10 primeros activos, ordenados por fechaProgramada asc.
    final activosMant =
        mants
            .where((m) => m.estado != 'Finalizado' && m.estado != 'Rechazado')
            .toList()
          ..sort((a, b) {
            final fa = _parseDate(a.fechaProgramada);
            final fb = _parseDate(b.fechaProgramada);
            if (fa == null && fb == null) return a.uuid.compareTo(b.uuid);
            if (fa == null) return 1;
            if (fb == null) return -1;
            return fa.compareTo(fb);
          });

    final ubisById = {for (final u in ubis) u.uuid: u.nombre};
    final proximosMants = activosMant.take(10).map((m) {
      return MantenimientoResumen(
        uuid: m.uuid,
        descripcion: m.descripcion,
        ubicacionNombre: ubisById[m.ubicacionUuid],
        fechaProgramada: m.fechaProgramada,
        estado: m.estado,
        urgente: m.urgente,
        tipo: m.tipo,
      );
    }).toList();

    // ── Inventario ────────────────────────────────────────
    final alertas = <InventarioAlerta>[];
    for (final p in prods) {
      if (!p.bajoMinimo) continue;
      alertas.add(
        InventarioAlerta(
          tipo: 'Producto',
          codigo: p.codigo,
          descripcion: p.descripcion,
          stock: p.stock,
          minimo: p.minimo,
        ),
      );
    }
    for (final r in reps) {
      if (!r.bajoMinimo) continue;
      alertas.add(
        InventarioAlerta(
          tipo: 'Repuesto',
          codigo: r.codigo,
          descripcion: r.nombre,
          stock: r.stock,
          minimo: r.minimo,
        ),
      );
    }

    // ── Recordatorios ─────────────────────────────────────
    var recActivos = 0, recProximos7 = 0;
    final recProxList = <RecordatorioResumen>[];
    for (final r in recs) {
      if (r.activo) recActivos++;
      final f = _parseDate(r.fecha);
      if (f != null && f.isAfter(now) && f.isBefore(sieteDias)) {
        recProximos7++;
        if (recProxList.length < 10) {
          recProxList.add(
            RecordatorioResumen(
              uuid: r.uuid,
              fecha: r.fecha,
              descripcion: r.descripcion,
              periodicidad: r.periodicidad,
              tipo: r.tipo,
            ),
          );
        }
      }
    }

    // ── PPCL (7.18h pendiente) ────────────────────────────
    final mes = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    return DashboardData(
      generadoUtc: now.toUtc().toIso8601String(),
      mantenimientos: DashboardMantenimientos(
        total: mants.length,
        pendientes: pendientes,
        enCurso: enCurso,
        finalizados: finalizados,
        urgentes: urgentes,
        vencidos: vencidos,
        proximos7Dias: proximos7,
        proximos: proximosMants,
      ),
      inventario: DashboardInventario(
        productosBajoMinimo: prods.where((p) => p.bajoMinimo).length,
        repuestosBajoMinimo: reps.where((r) => r.bajoMinimo).length,
        alertas: alertas,
      ),
      recordatorios: DashboardRecordatorios(
        activos: recActivos,
        proximos7Dias: recProximos7,
        proximos: recProxList,
      ),
      ppcl: DashboardPpcl(mes: mes, totalRegistros: 0, porTabla: const {}),
    );
  }

  // ── Helpers de paginación ─────────────────────────────

  Future<List<MantenimientoDto>> _allMantenimientos() async {
    final all = <MantenimientoDto>[];
    var page = 1;
    while (true) {
      final r = await mantenimientos.list(page: page, pageSize: 500);
      all.addAll(r.items);
      if (!r.hasMore) break;
      page++;
      if (page > 100) break; // safety
    }
    return all;
  }

  Future<List<RecordatorioDto>> _allRecordatorios() async {
    final all = <RecordatorioDto>[];
    var page = 1;
    while (true) {
      final r = await recordatorios.list(page: page, pageSize: 500);
      all.addAll(r.items);
      if (!r.hasMore) break;
      page++;
      if (page > 100) break;
    }
    return all;
  }

  Future<List<ProductoDto>> _allProductosBajoMin() async {
    final all = <ProductoDto>[];
    var page = 1;
    while (true) {
      final r = await inventario.listProductos(
        page: page,
        pageSize: 500,
        bajoMinimo: true,
      );
      all.addAll(r.items);
      if (!r.hasMore) break;
      page++;
      if (page > 100) break;
    }
    return all;
  }

  Future<List<RepuestoDto>> _allRepuestosBajoMin() async {
    final all = <RepuestoDto>[];
    var page = 1;
    while (true) {
      final r = await inventario.listRepuestos(
        page: page,
        pageSize: 500,
        bajoMinimo: true,
      );
      all.addAll(r.items);
      if (!r.hasMore) break;
      page++;
      if (page > 100) break;
    }
    return all;
  }

  static DateTime? _parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }
}
