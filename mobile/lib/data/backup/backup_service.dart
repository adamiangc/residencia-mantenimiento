import 'dart:convert';

import '../local/app_database.dart';

/// Exporta/importa el almacén local (Drift) a un JSON.
///
/// El backup contiene:
/// - `syncRecords`: todos los registros sincronizados (pro + ppcl)
/// - `outbox`: cambios locales pendientes de subir al backend
/// - `syncState`: marcas de agua (lastProSeq, lastPpclSeq)
class BackupService {
  final AppDatabase _db;
  BackupService(this._db);

  static const int backupVersion = 1;

  Future<String> exportJson() async {
    final records = await _db.select(_db.syncRecords).get();
    final outboxItems = await _db.select(_db.outbox).get();
    final syncState = await _db.select(_db.syncStateTable).get();

    final payload = <String, dynamic>{
      'app': 'residencia_mobile',
      'version': backupVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'syncRecords': records.map((r) => r.toJson()).toList(),
      'outbox': outboxItems.map((o) => o.toJson()).toList(),
      'syncState': syncState.map((s) => s.toJson()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Sustituye el almacén local por el contenido del backup.
  ///
  /// Lanza [FormatException] si el JSON no es válido o la versión no es
  /// compatible. La operación es atómica (transacción): si algo falla, no
  /// deja el almacén a medias.
  Future<BackupImportResult> importJson(String json) async {
    final dynamic parsed;
    try {
      parsed = jsonDecode(json);
    } catch (e) {
      throw FormatException('JSON inválido: $e');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const FormatException('El backup debe ser un objeto JSON.');
    }

    final version = parsed['version'];
    if (version is! int || version != backupVersion) {
      throw FormatException(
        'Versión de backup no compatible: $version '
        '(esperado $backupVersion).',
      );
    }

    final records = ((parsed['syncRecords'] as List?) ?? const [])
        .map((e) => SyncRecord.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    final outboxItems = ((parsed['outbox'] as List?) ?? const [])
        .map((e) => OutboxData.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    final syncStates = ((parsed['syncState'] as List?) ?? const [])
        .map((e) =>
            SyncStateTableData.fromJson((e as Map).cast<String, dynamic>()))
        .toList();

    await _db.transaction(() async {
      await _db.delete(_db.syncRecords).go();
      await _db.delete(_db.outbox).go();
      await _db.delete(_db.syncStateTable).go();

      for (final r in records) {
        await _db.into(_db.syncRecords).insert(r);
      }
      for (final o in outboxItems) {
        await _db.into(_db.outbox).insert(o);
      }
      for (final s in syncStates) {
        await _db.into(_db.syncStateTable).insert(s);
      }
    });

    return BackupImportResult(
      syncRecords: records.length,
      outbox: outboxItems.length,
      syncState: syncStates.length,
    );
  }
}

class BackupImportResult {
  final int syncRecords;
  final int outbox;
  final int syncState;
  const BackupImportResult({
    required this.syncRecords,
    required this.outbox,
    required this.syncState,
  });
}