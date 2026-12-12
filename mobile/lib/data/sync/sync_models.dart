import 'package:meta/meta.dart';

/// Un cambio pendiente que el cliente envía al servidor.
@immutable
class SyncChange {
  final String entidad;
  final String uuid;
  final String accion; // 'upsert' | 'delete'
  final Map<String, dynamic>? payload;
  final String updatedAt; // ISO-8601
  final int? baseServerSeq;

  const SyncChange({
    required this.entidad,
    required this.uuid,
    required this.accion,
    this.payload,
    required this.updatedAt,
    this.baseServerSeq,
  });

  Map<String, dynamic> toJson() => {
        'entidad': entidad,
        'uuid': uuid,
        'accion': accion,
        if (payload != null) 'payload': payload,
        'updatedAt': updatedAt,
        'baseServerSeq': baseServerSeq,
      };

  factory SyncChange.upsert({
    required String entidad,
    required String uuid,
    required Map<String, dynamic> payload,
    required int? baseServerSeq,
    DateTime? at,
  }) =>
      SyncChange(
        entidad: entidad,
        uuid: uuid,
        accion: 'upsert',
        payload: payload,
        updatedAt: (at ?? DateTime.now().toUtc()).toIso8601String(),
        baseServerSeq: baseServerSeq,
      );

  factory SyncChange.delete({
    required String entidad,
    required String uuid,
    required int? baseServerSeq,
    DateTime? at,
  }) =>
      SyncChange(
        entidad: entidad,
        uuid: uuid,
        accion: 'delete',
        updatedAt: (at ?? DateTime.now().toUtc()).toIso8601String(),
        baseServerSeq: baseServerSeq,
      );
}

class SyncRequest {
  final int lastProSeq;
  final int lastPpclSeq;
  final List<SyncChange> cambios;

  const SyncRequest({
    required this.lastProSeq,
    required this.lastPpclSeq,
    required this.cambios,
  });

  Map<String, dynamic> toJson() => {
        'lastProSeq': lastProSeq,
        'lastPpclSeq': lastPpclSeq,
        'cambios': cambios.map((c) => c.toJson()).toList(),
      };
}

class SyncBorrado {
  final String entidad;
  final String uuid;
  final String fechaBorrado;
  final int serverSeq;

  const SyncBorrado({
    required this.entidad,
    required this.uuid,
    required this.fechaBorrado,
    required this.serverSeq,
  });

  factory SyncBorrado.fromJson(Map<String, dynamic> j) => SyncBorrado(
        entidad: j['entidad'] as String,
        uuid: j['uuid'] as String,
        fechaBorrado: j['fechaBorrado'] as String,
        serverSeq: (j['serverSeq'] as num).toInt(),
      );
}

class SyncChannelResult {
  /// Cada elemento es un registro "tal cual" con el snake/Pascal que usa la BD.
  final List<Map<String, dynamic>> cambios;
  final List<SyncBorrado> borrados;
  final int serverSeq;

  const SyncChannelResult({
    required this.cambios,
    required this.borrados,
    required this.serverSeq,
  });

  factory SyncChannelResult.fromJson(Map<String, dynamic> j) => SyncChannelResult(
        cambios: (j['cambios'] as List)
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList(),
        borrados: (j['borrados'] as List)
            .map((e) => SyncBorrado.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        serverSeq: (j['serverSeq'] as num).toInt(),
      );
}

class SyncConflict {
  final String entidad;
  final String uuid;
  final String motivo; // 'SERVER_WINS'
  final int serverSeq;

  const SyncConflict({
    required this.entidad,
    required this.uuid,
    required this.motivo,
    required this.serverSeq,
  });

  factory SyncConflict.fromJson(Map<String, dynamic> j) => SyncConflict(
        entidad: j['entidad'] as String,
        uuid: j['uuid'] as String,
        motivo: j['motivo'] as String,
        serverSeq: (j['serverSeq'] as num).toInt(),
      );
}

class SyncResponse {
  final String serverTime;
  final SyncChannelResult pro;
  final SyncChannelResult ppcl;
  final List<SyncConflict> conflictos;

  const SyncResponse({
    required this.serverTime,
    required this.pro,
    required this.ppcl,
    required this.conflictos,
  });

  factory SyncResponse.fromJson(Map<String, dynamic> j) => SyncResponse(
        serverTime: j['serverTime'] as String,
        pro: SyncChannelResult.fromJson((j['pro'] as Map).cast<String, dynamic>()),
        ppcl: SyncChannelResult.fromJson((j['ppcl'] as Map).cast<String, dynamic>()),
        conflictos: (j['conflictos'] as List)
            .map((e) => SyncConflict.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

/// Resultado resumido que el `SyncService` devuelve a la UI.
class SyncResult {
  final int appliedServerChanges;
  final int appliedTombstones;
  final int pushedChanges;
  final int conflicts;
  final DateTime serverTime;

  const SyncResult({
    required this.appliedServerChanges,
    required this.appliedTombstones,
    required this.pushedChanges,
    required this.conflicts,
    required this.serverTime,
  });

  @override
  String toString() =>
      'SyncResult(server=${appliedServerChanges + appliedTombstones}, '
      'pushed=$pushedChanges, conflicts=$conflicts, at=$serverTime)';
}