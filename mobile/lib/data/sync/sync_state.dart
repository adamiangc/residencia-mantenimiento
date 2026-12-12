import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Marca de agua por canal.
class SyncState {
  final int lastProSeq;
  final int lastPpclSeq;

  const SyncState({this.lastProSeq = 0, this.lastPpclSeq = 0});

  SyncState copyWith({int? lastProSeq, int? lastPpclSeq}) => SyncState(
        lastProSeq: lastProSeq ?? this.lastProSeq,
        lastPpclSeq: lastPpclSeq ?? this.lastPpclSeq,
      );

  Map<String, dynamic> toJson() => {
        'lastProSeq': lastProSeq,
        'lastPpclSeq': lastPpclSeq,
      };

  factory SyncState.fromJson(Map<String, dynamic> j) => SyncState(
        lastProSeq: (j['lastProSeq'] as num?)?.toInt() ?? 0,
        lastPpclSeq: (j['lastPpclSeq'] as num?)?.toInt() ?? 0,
      );
}

/// Contrato de persistencia del estado. En la PARTE 7 lo implementa Drift.
abstract class SyncStateStorage {
  Future<SyncState> load();
  Future<void> save(SyncState state);
}

/// Implementación simple basada en un JSON en el directorio de documentos.
/// Sirve para desarrollo y para la herramienta de verificación por CLI.
class JsonFileSyncStateStorage implements SyncStateStorage {
  final String filePath;

  JsonFileSyncStateStorage({required this.filePath});

  static Future<JsonFileSyncStateStorage> open() async {
    final dir = await getApplicationDocumentsDirectory();
    return JsonFileSyncStateStorage(
      filePath: '${dir.path}/sync_state.json',
    );
  }

  @override
  Future<SyncState> load() async {
    final f = File(filePath);
    if (!await f.exists()) return const SyncState();
    try {
      final raw = await f.readAsString();
      if (raw.trim().isEmpty) return const SyncState();
      return SyncState.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return const SyncState();
    }
  }

  @override
  Future<void> save(SyncState state) async {
    final f = File(filePath);
    await f.writeAsString(jsonEncode(state.toJson()), flush: true);
  }
}

/// Implementación en memoria (útil para tests y para el script de verificación).
class MemorySyncStateStorage implements SyncStateStorage {
  SyncState _state = const SyncState();

  @override
  Future<SyncState> load() async => _state;

  @override
  Future<void> save(SyncState state) async => _state = state;
}