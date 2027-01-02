import '../local/drift_sync_store.dart';
import 'punto_muestreo_models.dart';

/// Repositorio offline-first de Puntos de muestreo sobre Drift.
/// Solo lectura (se gestionan en el PC y bajan por `/api/sync`).
class PuntoMuestreoLocalRepository {
  final DriftSyncStore _store;
  PuntoMuestreoLocalRepository(this._store);

  static const _entidad = 'PuntosMuestreo';

  Future<List<PuntoMuestreoDto>> list() async {
    final raw = await _store.queryByEntidad(_entidad);
    final items = raw.map((j) => PuntoMuestreoDto.fromJson(j)).toList();
    items.sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );
    return items;
  }
}