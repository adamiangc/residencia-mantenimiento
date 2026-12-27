import 'dart:math';

import 'nota_models.dart';
import '../local/drift_sync_store.dart';
import '../maintenance/maintenance_models.dart'; // PagedResult

class NotaLocalRepository {
  final DriftSyncStore _store;
  NotaLocalRepository(this._store);

  static const _entidad = 'Notas';

  // ── LECTURA (solo Drift, cero red) ─────────────────────────────

  Future<PagedResult<NotaDto>> list({
    int page = 1,
    int pageSize = 20,
    bool? completada,
    String? prioridad,
    String? ubicacionUuid,
    String? q,
  }) async {
    final raw = await _store.queryByEntidad(_entidad);
    var items = raw.map((j) => NotaDto.fromJson(j)).toList();

    if (completada != null) {
      items = items.where((n) => n.completada == completada).toList();
    }
    if (prioridad != null && prioridad.isNotEmpty) {
      items = items.where((n) => n.prioridad == prioridad).toList();
    }
    if (ubicacionUuid != null && ubicacionUuid.isNotEmpty) {
      items = items.where((n) => n.ubicacionUuid == ubicacionUuid).toList();
    }
    if (q != null && q.isNotEmpty) {
      final t = q.toLowerCase();
      items = items
          .where(
            (n) =>
                n.titulo.toLowerCase().contains(t) ||
                (n.descripcion ?? '').toLowerCase().contains(t),
          )
          .toList();
    }

    items.sort((a, b) {
      final c1 = b.fechaCreacion.compareTo(a.fechaCreacion);
      if (c1 != 0) return c1;
      return b.uuid.compareTo(a.uuid);
    });

    final total = items.length;
    final start = (page - 1) * pageSize;
    final pageItems = start >= items.length
        ? <NotaDto>[]
        : items.sublist(start, (start + pageSize).clamp(0, items.length));

    return PagedResult(
      items: pageItems,
      page: page,
      pageSize: pageSize,
      total: total,
    );
  }

  Future<NotaDto> getByUuid(String uuid) async {
    final raw = await _store.findByUuid(_entidad, uuid);
    if (raw == null) {
      throw StateError('Nota no encontrada en local');
    }
    return NotaDto.fromJson(raw);
  }

  // ── ESCRITURA (Drift + Outbox en una transacción) ───────────────

  Future<NotaDto> create({
    required String titulo,
    String? descripcion,
    String prioridad = 'media',
    String? ubicacionUuid,
    String? fecha,
    String? hora,
  }) async {
    final uuid = _generateUuidV4();
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      'entidad': _entidad,
      'uuid': uuid,
      'serverSeq': 0,
      'titulo': titulo,
      'descripcion': descripcion,
      'prioridad': prioridad,
      'ubicacionUuid': ubicacionUuid,
      'fecha': fecha,
      'hora': hora,
      'pausadoHasta': null,
      'completada': false,
      'fechaCreacion': now,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: null,
    );
    return NotaDto.fromJson(payload);
  }

  Future<NotaDto> update(
    String uuid, {
    required String titulo,
    String? descripcion,
    required String prioridad,
    String? ubicacionUuid,
    String? fecha,
    String? hora,
    String? pausadoHasta,
    bool? completada,
  }) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) throw StateError('Nota no encontrada en local');
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'entidad': _entidad,
      'uuid': uuid,
      'titulo': titulo,
      'descripcion': descripcion,
      'prioridad': prioridad,
      'ubicacionUuid': ubicacionUuid,
      'fecha': fecha,
      'hora': hora,
      'pausadoHasta': pausadoHasta,
      'completada': completada ?? (existing['completada'] as bool? ?? false),
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return NotaDto.fromJson(payload);
  }

  Future<NotaDto> completar(String uuid, bool completada) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) throw StateError('Nota no encontrada en local');
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'completada': completada,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return NotaDto.fromJson(payload);
  }

  Future<NotaDto> pausarNotificaciones(String uuid, String? hasta) async {
    final existing = await _store.findByUuid(_entidad, uuid);
    if (existing == null) throw StateError('Nota no encontrada en local');
    final baseSeq = await _store.findServerSeq(_entidad, uuid);
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = <String, dynamic>{
      ...existing,
      'pausadoHasta': hasta,
      'fechaModificacion': now,
    };
    await _store.applyLocalChange(
      entidad: _entidad,
      uuid: uuid,
      payload: payload,
      baseServerSeq: baseSeq,
    );
    return NotaDto.fromJson(payload);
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
