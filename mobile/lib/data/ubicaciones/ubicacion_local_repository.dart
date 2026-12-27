// mobile/lib/data/ubicaciones/ubicacion_local_repository.dart
import '../local/drift_sync_store.dart';
import 'ubicacion_models.dart';

/// Repositorio offline-first de Ubicaciones sobre Drift.
///
/// En móvil las ubicaciones son de solo lectura: se gestionan en el PC y
/// bajan por /api/sync. Solo se usan para dropdowns en formularios.
class UbicacionLocalRepository {
  final DriftSyncStore _store;
  UbicacionLocalRepository(this._store);

  static const _entidad = 'Ubicaciones';

  /// Devuelve todas las ubicaciones locales, ordenadas por nombre.
  /// Si Drift aún no tiene datos (nunca se ha sincronizado), devuelve [].
  Future<List<UbicacionDto>> list() async {
    final raw = await _store.queryByEntidad(_entidad);
    final items = raw.map((j) => UbicacionDto.fromJson(j)).toList();
    items.sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );
    return items;
  }

  /// Devuelve la ubicación o null si no está en local.
  Future<UbicacionDto?> getByUuid(String uuid) async {
    final raw = await _store.findByUuid(_entidad, uuid);
    if (raw == null) return null;
    return UbicacionDto.fromJson(raw);
  }
}