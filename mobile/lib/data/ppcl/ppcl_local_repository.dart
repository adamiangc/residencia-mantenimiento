import '../local/drift_sync_store.dart';
import '../maintenance/maintenance_models.dart';
import 'ppcl_models.dart';

import 'dart:math';

/// Repositorio offline-first de PPCL sobre Drift.
///
/// Las 9 tablas PPCL viajan por `/api/sync` (verificado en SyncRegistry.cs:
/// `EsPpcl = true`). Leemos de `sync_records` con `entidad = 'Ppcl...'`
/// y escribimos con `applyLocalChange` (Drift + Outbox).
class PpclLocalRepository {
  final DriftSyncStore _store;
  PpclLocalRepository(this._store);

  static String _entity(String slug) {
    final t = ppclTablas.firstWhere(
      (t) => t.slug == slug,
      orElse: () => throw ArgumentError('Slug PPCL desconocido: $slug'),
    );
    return t.entidad;
  }

  Future<PagedResult<PpclRecordDto>> listByTabla(
    String slug, {
    String? mes,
    int page = 1,
    int pageSize = 20,
  }) async {
    final entity = _entity(slug);
    final raw = await _store.queryByEntidad(entity);
    var items = raw.map((j) => PpclRecordDto.fromJson(j)).toList();

    if (mes != null && mes.isNotEmpty) {
      items = items
          .where((r) => (r.datos['Mes']?.toString() ?? '') == mes)
          .toList();
    }

    items.sort((a, b) {
      final fa = a.datos['Fecha']?.toString() ?? '';
      final fb = b.datos['Fecha']?.toString() ?? '';
      final c = fb.compareTo(fa);
      if (c != 0) return c;
      return b.uuid.compareTo(a.uuid);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <PpclRecordDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }

  Future<PpclMesAgregado> getMes(String mes) async {
    final porTabla = <String, List<PpclRecordDto>>{};
    for (final t in ppclTablas) {
      final raw = await _store.queryByEntidad(t.entidad);
      final items = raw
          .map((j) => PpclRecordDto.fromJson(j))
          .where((r) => (r.datos['Mes']?.toString() ?? '') == mes)
          .toList();
      items.sort((a, b) {
        final fa = a.datos['Fecha']?.toString() ?? '';
        final fb = b.datos['Fecha']?.toString() ?? '';
        return fb.compareTo(fa);
      });
      porTabla[t.entidad] = items;
    }
    return PpclMesAgregado(mes: mes, porTabla: porTabla);
  }

  Future<PpclRecordDto> getByUuid(String slug, String uuid) async {
    final entity = _entity(slug);
    final raw = await _store.findByUuid(entity, uuid);
    if (raw == null) {
      throw StateError('Registro PPCL no encontrado en local');
    }
    return PpclRecordDto.fromJson(raw);
  }

  Future<PpclRecordDto> create(String slug, Map<String, dynamic> data) async {
    final entity = _entity(slug);
    final uuid = _generateUuidV4();
    final now = DateTime.now().toUtc().toIso8601String();
    final fullPayload = <String, dynamic>{
      ...data,
      'entidad': entity,
      'uuid': uuid,
      'serverSeq': 0,
      'fechaCreacion': now,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: entity,
      uuid: uuid,
      payload: fullPayload,
      baseServerSeq: null,
    );
    return PpclRecordDto.fromJson(fullPayload);
  }

  Future<PpclRecordDto> update(
    String slug,
    String uuid,
    Map<String, dynamic> data,
  ) async {
    final entity = _entity(slug);
    final existing = await _store.findByUuid(entity, uuid);
    final baseSeq = await _store.findServerSeq(entity, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final fullPayload = <String, dynamic>{
      ...(existing ?? const <String, dynamic>{}),
      ...data,
      'entidad': entity,
      'uuid': uuid,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: entity,
      uuid: uuid,
      payload: fullPayload,
      baseServerSeq: baseSeq,
    );
    return PpclRecordDto.fromJson(fullPayload);
  }

  static String _generateUuidV4() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(List<int> b) =>
        b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
    return '${hex(bytes.sublist(0, 4))}-'
        '${hex(bytes.sublist(4, 6))}-'
        '${hex(bytes.sublist(6, 8))}-'
        '${hex(bytes.sublist(8, 10))}-'
        '${hex(bytes.sublist(10, 16))}';
  }

  // Cache de Random.secure() para no abrirlo en cada UUID.
}
