// mobile/lib/data/recordatorios/recordatorio_local_repository.dart
import '../local/drift_sync_store.dart';
import '../maintenance/maintenance_models.dart';
import 'recordatorio_models.dart';

/// Repositorio offline-first de Recordatorios sobre Drift.
///
/// En móvil los recordatorios son de solo lectura: se gestionan en el PC y
/// bajan por /api/sync. Se usan en RecordatoriosScreen y, tras 7.18f, en
/// NotificationController/AvisoController para programar avisos.
class RecordatorioLocalRepository {
  final DriftSyncStore _store;
  RecordatorioLocalRepository(this._store);

  static const _entidad = 'Recordatorios';

  Future<PagedResult<RecordatorioDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? activo,
  }) async {
    final raw = await _store.queryByEntidad(_entidad);
    var items = raw.map((j) => RecordatorioDto.fromJson(j)).toList();

    if (activo != null) {
      items = items.where((r) => r.activo == activo).toList();
    }

    // Próximos vencimientos primero: fecha ascendente, nulls al final.
    items.sort((a, b) {
      final fa = a.fecha;
      final fb = b.fecha;
      if (fa == null && fb == null) return a.uuid.compareTo(b.uuid);
      if (fa == null) return 1;
      if (fb == null) return -1;
      final c = fa.compareTo(fb);
      if (c != 0) return c;
      return a.uuid.compareTo(b.uuid);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <RecordatorioDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }
}