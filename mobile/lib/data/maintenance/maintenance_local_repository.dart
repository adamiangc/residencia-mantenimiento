import 'dart:math';

import '../local/drift_sync_store.dart';
import 'maintenance_models.dart';

/// Repositorio offline-first de Mantenimientos sobre Drift.
///
/// - Lecturas: siempre desde `SyncRecords` (filtrado por `entidad =
///   'Mantenimientos'` y `isDeleted = false`).
/// - Escrituras: se insertan/actualizan en `SyncRecords` y se encolan en
///   `Outbox` para el próximo `POST /api/sync`.
class MaintenanceLocalRepository {
  final DriftSyncStore _store;
  MaintenanceLocalRepository(this._store);

  static const _entidad = 'Mantenimientos';

  Future<PagedResult<MantenimientoDto>> list({
    int page = 1,
    int pageSize = 20,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
    String? tecnico,
  }) async {
    final raw = await _store.queryByEntidad(_entidad);
    var items = raw.map((j) => MantenimientoDto.fromJson(j)).toList();

    if (estado != null && estado.isNotEmpty) {
      items = items.where((m) => m.estado == estado).toList();
    }
    if (fechaInicio != null && fechaInicio.isNotEmpty) {
      items = items
          .where((m) => (m.fechaProgramada ?? '').compareTo(fechaInicio) >= 0)
          .toList();
    }
    if (fechaFin != null && fechaFin.isNotEmpty) {
      items = items
          .where((m) => (m.fechaProgramada ?? '').compareTo(fechaFin) <= 0)
          .toList();
    }
    if (tecnico != null && tecnico.isNotEmpty) {
      final t = tecnico.toLowerCase();
      items = items
          .where((m) => (m.tecnico ?? '').toLowerCase().contains(t))
          .toList();
    }

    items.sort((a, b) {
      final cmp1 = (b.fechaProgramada ?? '').compareTo(a.fechaProgramada ?? '');
      if (cmp1 != 0) return cmp1;
      return b.fechaCreacion.compareTo(a.fechaCreacion);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <MantenimientoDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }

  Future<MantenimientoDto> getByUuid(String uuid) async {
    final raw = await _store.findByUuid(_entidad, uuid);
    if (raw == null) {
      throw StateError('Mantenimiento no encontrado en local');
    }
    return MantenimientoDto.fromJson(raw);
  }

  Future<MantenimientoDto> create({
    required String ubicacionUuid,
    required String descripcion,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
  }) async {
    final uuid = _generateUuidV4();
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'entidad': _entidad,
      'uuid': uuid,
      'serverSeq': 0,
      'ubicacionUuid': ubicacionUuid,
      'descripcion': descripcion,
      'fecha': fecha,
      'fechaProgramada': fechaProgramada,
      'tecnico': tecnico,
      'urgente': urgente,
      'estado': 'Pendiente',
      'tipo': tipo,
      'categoria': categoria,
      'recordatorioUuid': recordatorioUuid,
      'finalizadoDesde': null,
      'motivoRechazo': null,
      'pausadoHasta': null,
      'fechaCreacion': now,
      'fechaModificacion': now,
      'creadoPor': null,
      'modificadoPor': null,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: null,
    );
    return MantenimientoDto.fromJson(payload);
  }

  Future<MantenimientoDto> update(
    String uuid, {
    required String ubicacionUuid,
    required String descripcion,
    required String estado,
    required String tipo,
    String? fecha,
    String? fechaProgramada,
    String? tecnico,
    bool urgente = false,
    String? categoria,
    String? recordatorioUuid,
    String? pausadoHasta,
  }) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) {
      throw StateError('Mantenimiento no encontrado en local');
    }
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'entidad': _entidad,
      'uuid': uuid,
      'ubicacionUuid': ubicacionUuid,
      'descripcion': descripcion,
      'estado': estado,
      'tipo': tipo,
      'fecha': fecha,
      'fechaProgramada': fechaProgramada,
      'tecnico': tecnico,
      'urgente': urgente,
      'categoria': categoria,
      'recordatorioUuid': recordatorioUuid,
      'pausadoHasta': pausadoHasta,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return MantenimientoDto.fromJson(payload);
  }

  Future<MantenimientoDto> finalizar(
    String uuid, {
    String finalizadoDesde = 'Movil',
  }) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) {
      throw StateError('Mantenimiento no encontrado en local');
    }
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'entidad': _entidad,
      'uuid': uuid,
      'estado': 'Finalizado',
      'fecha': now,
      'finalizadoDesde': finalizadoDesde,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return MantenimientoDto.fromJson(payload);
  }

  Future<MantenimientoDto> rechazar(String uuid, String motivoRechazo) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) {
      throw StateError('Mantenimiento no encontrado en local');
    }
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'entidad': _entidad,
      'uuid': uuid,
      'estado': 'Rechazado',
      'motivoRechazo': motivoRechazo,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return MantenimientoDto.fromJson(payload);
  }

  Future<void> delete(String uuid) async {
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    await _store.applyLocalDelete(
      entidad: _entidad,
      uuid: uuid,
      baseServerSeq: baseSeq,
    );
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
}