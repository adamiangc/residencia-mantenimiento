import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Almacena todos los registros sincronizados (pro y ppcl) como JSON.
/// La clave primaria es (entidad, uuid) para no colisionar entre tablas.
class SyncRecords extends Table {
  TextColumn get entidad => text()();
  TextColumn get uuid => text()();
  TextColumn get payload => text()(); // JSON completo
  IntColumn get serverSeq => integer().withDefault(const Constant(0))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get fechaSincronizacion =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {entidad, uuid};
}

/// Bandeja de salida: cambios locales pendientes de enviar al servidor.
class Outbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entidad => text()();
  TextColumn get uuid => text()();
  TextColumn get accion => text()(); // 'upsert' | 'delete'
  TextColumn get payload => text().nullable()(); // JSON
  TextColumn get updatedAt => text()(); // ISO-8601
  IntColumn get baseServerSeq => integer().nullable()();
  IntColumn get intentos => integer().withDefault(const Constant(0))();
  TextColumn get estado => text().withDefault(const Constant('pending'))();
}

/// Marca de agua por canal. Singleton (siempre id=1).
class SyncStateTable extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get lastProSeq => integer().withDefault(const Constant(0))();
  IntColumn get lastPpclSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [SyncRecords, Outbox, SyncStateTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Base de datos en memoria (tests, scripts CLI).
  AppDatabase.memory() : super(NativeDatabase.memory());

  /// Base de datos persistente para la app real.
  ///
  /// Se usa LazyDatabase + NativeDatabase en el isolate principal (no
  /// `driftDatabase()`/createInBackground) porque en algunos dispositivos
  /// el background isolate se cuelga al reabrir la app tras un kill.
  factory AppDatabase.production() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/residencia_local.sqlite');
        return NativeDatabase(file);
      }),
    );
  }

  @override
  int get schemaVersion => 1;
}
