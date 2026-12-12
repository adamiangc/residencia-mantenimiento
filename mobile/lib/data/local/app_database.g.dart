// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SyncRecordsTable extends SyncRecords
    with TableInfo<$SyncRecordsTable, SyncRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entidadMeta = const VerificationMeta(
    'entidad',
  );
  @override
  late final GeneratedColumn<String> entidad = GeneratedColumn<String>(
    'entidad',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSeqMeta = const VerificationMeta(
    'serverSeq',
  );
  @override
  late final GeneratedColumn<int> serverSeq = GeneratedColumn<int>(
    'server_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fechaSincronizacionMeta =
      const VerificationMeta('fechaSincronizacion');
  @override
  late final GeneratedColumn<DateTime> fechaSincronizacion =
      GeneratedColumn<DateTime>(
        'fecha_sincronizacion',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
        defaultValue: currentDateAndTime,
      );
  @override
  List<GeneratedColumn> get $columns => [
    entidad,
    uuid,
    payload,
    serverSeq,
    isDeleted,
    fechaSincronizacion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entidad')) {
      context.handle(
        _entidadMeta,
        entidad.isAcceptableOrUnknown(data['entidad']!, _entidadMeta),
      );
    } else if (isInserting) {
      context.missing(_entidadMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('server_seq')) {
      context.handle(
        _serverSeqMeta,
        serverSeq.isAcceptableOrUnknown(data['server_seq']!, _serverSeqMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('fecha_sincronizacion')) {
      context.handle(
        _fechaSincronizacionMeta,
        fechaSincronizacion.isAcceptableOrUnknown(
          data['fecha_sincronizacion']!,
          _fechaSincronizacionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entidad, uuid};
  @override
  SyncRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRecord(
      entidad: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entidad'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      serverSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_seq'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      fechaSincronizacion: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fecha_sincronizacion'],
      )!,
    );
  }

  @override
  $SyncRecordsTable createAlias(String alias) {
    return $SyncRecordsTable(attachedDatabase, alias);
  }
}

class SyncRecord extends DataClass implements Insertable<SyncRecord> {
  final String entidad;
  final String uuid;
  final String payload;
  final int serverSeq;
  final bool isDeleted;
  final DateTime fechaSincronizacion;
  const SyncRecord({
    required this.entidad,
    required this.uuid,
    required this.payload,
    required this.serverSeq,
    required this.isDeleted,
    required this.fechaSincronizacion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entidad'] = Variable<String>(entidad);
    map['uuid'] = Variable<String>(uuid);
    map['payload'] = Variable<String>(payload);
    map['server_seq'] = Variable<int>(serverSeq);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['fecha_sincronizacion'] = Variable<DateTime>(fechaSincronizacion);
    return map;
  }

  SyncRecordsCompanion toCompanion(bool nullToAbsent) {
    return SyncRecordsCompanion(
      entidad: Value(entidad),
      uuid: Value(uuid),
      payload: Value(payload),
      serverSeq: Value(serverSeq),
      isDeleted: Value(isDeleted),
      fechaSincronizacion: Value(fechaSincronizacion),
    );
  }

  factory SyncRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncRecord(
      entidad: serializer.fromJson<String>(json['entidad']),
      uuid: serializer.fromJson<String>(json['uuid']),
      payload: serializer.fromJson<String>(json['payload']),
      serverSeq: serializer.fromJson<int>(json['serverSeq']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      fechaSincronizacion: serializer.fromJson<DateTime>(
        json['fechaSincronizacion'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entidad': serializer.toJson<String>(entidad),
      'uuid': serializer.toJson<String>(uuid),
      'payload': serializer.toJson<String>(payload),
      'serverSeq': serializer.toJson<int>(serverSeq),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'fechaSincronizacion': serializer.toJson<DateTime>(fechaSincronizacion),
    };
  }

  SyncRecord copyWith({
    String? entidad,
    String? uuid,
    String? payload,
    int? serverSeq,
    bool? isDeleted,
    DateTime? fechaSincronizacion,
  }) => SyncRecord(
    entidad: entidad ?? this.entidad,
    uuid: uuid ?? this.uuid,
    payload: payload ?? this.payload,
    serverSeq: serverSeq ?? this.serverSeq,
    isDeleted: isDeleted ?? this.isDeleted,
    fechaSincronizacion: fechaSincronizacion ?? this.fechaSincronizacion,
  );
  SyncRecord copyWithCompanion(SyncRecordsCompanion data) {
    return SyncRecord(
      entidad: data.entidad.present ? data.entidad.value : this.entidad,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      payload: data.payload.present ? data.payload.value : this.payload,
      serverSeq: data.serverSeq.present ? data.serverSeq.value : this.serverSeq,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      fechaSincronizacion: data.fechaSincronizacion.present
          ? data.fechaSincronizacion.value
          : this.fechaSincronizacion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncRecord(')
          ..write('entidad: $entidad, ')
          ..write('uuid: $uuid, ')
          ..write('payload: $payload, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('fechaSincronizacion: $fechaSincronizacion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    entidad,
    uuid,
    payload,
    serverSeq,
    isDeleted,
    fechaSincronizacion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncRecord &&
          other.entidad == this.entidad &&
          other.uuid == this.uuid &&
          other.payload == this.payload &&
          other.serverSeq == this.serverSeq &&
          other.isDeleted == this.isDeleted &&
          other.fechaSincronizacion == this.fechaSincronizacion);
}

class SyncRecordsCompanion extends UpdateCompanion<SyncRecord> {
  final Value<String> entidad;
  final Value<String> uuid;
  final Value<String> payload;
  final Value<int> serverSeq;
  final Value<bool> isDeleted;
  final Value<DateTime> fechaSincronizacion;
  final Value<int> rowid;
  const SyncRecordsCompanion({
    this.entidad = const Value.absent(),
    this.uuid = const Value.absent(),
    this.payload = const Value.absent(),
    this.serverSeq = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.fechaSincronizacion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncRecordsCompanion.insert({
    required String entidad,
    required String uuid,
    required String payload,
    this.serverSeq = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.fechaSincronizacion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entidad = Value(entidad),
       uuid = Value(uuid),
       payload = Value(payload);
  static Insertable<SyncRecord> custom({
    Expression<String>? entidad,
    Expression<String>? uuid,
    Expression<String>? payload,
    Expression<int>? serverSeq,
    Expression<bool>? isDeleted,
    Expression<DateTime>? fechaSincronizacion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entidad != null) 'entidad': entidad,
      if (uuid != null) 'uuid': uuid,
      if (payload != null) 'payload': payload,
      if (serverSeq != null) 'server_seq': serverSeq,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (fechaSincronizacion != null)
        'fecha_sincronizacion': fechaSincronizacion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncRecordsCompanion copyWith({
    Value<String>? entidad,
    Value<String>? uuid,
    Value<String>? payload,
    Value<int>? serverSeq,
    Value<bool>? isDeleted,
    Value<DateTime>? fechaSincronizacion,
    Value<int>? rowid,
  }) {
    return SyncRecordsCompanion(
      entidad: entidad ?? this.entidad,
      uuid: uuid ?? this.uuid,
      payload: payload ?? this.payload,
      serverSeq: serverSeq ?? this.serverSeq,
      isDeleted: isDeleted ?? this.isDeleted,
      fechaSincronizacion: fechaSincronizacion ?? this.fechaSincronizacion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entidad.present) {
      map['entidad'] = Variable<String>(entidad.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (serverSeq.present) {
      map['server_seq'] = Variable<int>(serverSeq.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (fechaSincronizacion.present) {
      map['fecha_sincronizacion'] = Variable<DateTime>(
        fechaSincronizacion.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncRecordsCompanion(')
          ..write('entidad: $entidad, ')
          ..write('uuid: $uuid, ')
          ..write('payload: $payload, ')
          ..write('serverSeq: $serverSeq, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('fechaSincronizacion: $fechaSincronizacion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entidadMeta = const VerificationMeta(
    'entidad',
  );
  @override
  late final GeneratedColumn<String> entidad = GeneratedColumn<String>(
    'entidad',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accionMeta = const VerificationMeta('accion');
  @override
  late final GeneratedColumn<String> accion = GeneratedColumn<String>(
    'accion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseServerSeqMeta = const VerificationMeta(
    'baseServerSeq',
  );
  @override
  late final GeneratedColumn<int> baseServerSeq = GeneratedColumn<int>(
    'base_server_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _intentosMeta = const VerificationMeta(
    'intentos',
  );
  @override
  late final GeneratedColumn<int> intentos = GeneratedColumn<int>(
    'intentos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _estadoMeta = const VerificationMeta('estado');
  @override
  late final GeneratedColumn<String> estado = GeneratedColumn<String>(
    'estado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entidad,
    uuid,
    accion,
    payload,
    updatedAt,
    baseServerSeq,
    intentos,
    estado,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entidad')) {
      context.handle(
        _entidadMeta,
        entidad.isAcceptableOrUnknown(data['entidad']!, _entidadMeta),
      );
    } else if (isInserting) {
      context.missing(_entidadMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('accion')) {
      context.handle(
        _accionMeta,
        accion.isAcceptableOrUnknown(data['accion']!, _accionMeta),
      );
    } else if (isInserting) {
      context.missing(_accionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('base_server_seq')) {
      context.handle(
        _baseServerSeqMeta,
        baseServerSeq.isAcceptableOrUnknown(
          data['base_server_seq']!,
          _baseServerSeqMeta,
        ),
      );
    }
    if (data.containsKey('intentos')) {
      context.handle(
        _intentosMeta,
        intentos.isAcceptableOrUnknown(data['intentos']!, _intentosMeta),
      );
    }
    if (data.containsKey('estado')) {
      context.handle(
        _estadoMeta,
        estado.isAcceptableOrUnknown(data['estado']!, _estadoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entidad: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entidad'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      accion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}accion'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      baseServerSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_server_seq'],
      ),
      intentos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}intentos'],
      )!,
      estado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estado'],
      )!,
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final int id;
  final String entidad;
  final String uuid;
  final String accion;
  final String? payload;
  final String updatedAt;
  final int? baseServerSeq;
  final int intentos;
  final String estado;
  const OutboxData({
    required this.id,
    required this.entidad,
    required this.uuid,
    required this.accion,
    this.payload,
    required this.updatedAt,
    this.baseServerSeq,
    required this.intentos,
    required this.estado,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entidad'] = Variable<String>(entidad);
    map['uuid'] = Variable<String>(uuid);
    map['accion'] = Variable<String>(accion);
    if (!nullToAbsent || payload != null) {
      map['payload'] = Variable<String>(payload);
    }
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || baseServerSeq != null) {
      map['base_server_seq'] = Variable<int>(baseServerSeq);
    }
    map['intentos'] = Variable<int>(intentos);
    map['estado'] = Variable<String>(estado);
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      id: Value(id),
      entidad: Value(entidad),
      uuid: Value(uuid),
      accion: Value(accion),
      payload: payload == null && nullToAbsent
          ? const Value.absent()
          : Value(payload),
      updatedAt: Value(updatedAt),
      baseServerSeq: baseServerSeq == null && nullToAbsent
          ? const Value.absent()
          : Value(baseServerSeq),
      intentos: Value(intentos),
      estado: Value(estado),
    );
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(
      id: serializer.fromJson<int>(json['id']),
      entidad: serializer.fromJson<String>(json['entidad']),
      uuid: serializer.fromJson<String>(json['uuid']),
      accion: serializer.fromJson<String>(json['accion']),
      payload: serializer.fromJson<String?>(json['payload']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      baseServerSeq: serializer.fromJson<int?>(json['baseServerSeq']),
      intentos: serializer.fromJson<int>(json['intentos']),
      estado: serializer.fromJson<String>(json['estado']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entidad': serializer.toJson<String>(entidad),
      'uuid': serializer.toJson<String>(uuid),
      'accion': serializer.toJson<String>(accion),
      'payload': serializer.toJson<String?>(payload),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'baseServerSeq': serializer.toJson<int?>(baseServerSeq),
      'intentos': serializer.toJson<int>(intentos),
      'estado': serializer.toJson<String>(estado),
    };
  }

  OutboxData copyWith({
    int? id,
    String? entidad,
    String? uuid,
    String? accion,
    Value<String?> payload = const Value.absent(),
    String? updatedAt,
    Value<int?> baseServerSeq = const Value.absent(),
    int? intentos,
    String? estado,
  }) => OutboxData(
    id: id ?? this.id,
    entidad: entidad ?? this.entidad,
    uuid: uuid ?? this.uuid,
    accion: accion ?? this.accion,
    payload: payload.present ? payload.value : this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
    baseServerSeq: baseServerSeq.present
        ? baseServerSeq.value
        : this.baseServerSeq,
    intentos: intentos ?? this.intentos,
    estado: estado ?? this.estado,
  );
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      id: data.id.present ? data.id.value : this.id,
      entidad: data.entidad.present ? data.entidad.value : this.entidad,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      accion: data.accion.present ? data.accion.value : this.accion,
      payload: data.payload.present ? data.payload.value : this.payload,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      baseServerSeq: data.baseServerSeq.present
          ? data.baseServerSeq.value
          : this.baseServerSeq,
      intentos: data.intentos.present ? data.intentos.value : this.intentos,
      estado: data.estado.present ? data.estado.value : this.estado,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('id: $id, ')
          ..write('entidad: $entidad, ')
          ..write('uuid: $uuid, ')
          ..write('accion: $accion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('baseServerSeq: $baseServerSeq, ')
          ..write('intentos: $intentos, ')
          ..write('estado: $estado')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entidad,
    uuid,
    accion,
    payload,
    updatedAt,
    baseServerSeq,
    intentos,
    estado,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData &&
          other.id == this.id &&
          other.entidad == this.entidad &&
          other.uuid == this.uuid &&
          other.accion == this.accion &&
          other.payload == this.payload &&
          other.updatedAt == this.updatedAt &&
          other.baseServerSeq == this.baseServerSeq &&
          other.intentos == this.intentos &&
          other.estado == this.estado);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<int> id;
  final Value<String> entidad;
  final Value<String> uuid;
  final Value<String> accion;
  final Value<String?> payload;
  final Value<String> updatedAt;
  final Value<int?> baseServerSeq;
  final Value<int> intentos;
  final Value<String> estado;
  const OutboxCompanion({
    this.id = const Value.absent(),
    this.entidad = const Value.absent(),
    this.uuid = const Value.absent(),
    this.accion = const Value.absent(),
    this.payload = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.baseServerSeq = const Value.absent(),
    this.intentos = const Value.absent(),
    this.estado = const Value.absent(),
  });
  OutboxCompanion.insert({
    this.id = const Value.absent(),
    required String entidad,
    required String uuid,
    required String accion,
    this.payload = const Value.absent(),
    required String updatedAt,
    this.baseServerSeq = const Value.absent(),
    this.intentos = const Value.absent(),
    this.estado = const Value.absent(),
  }) : entidad = Value(entidad),
       uuid = Value(uuid),
       accion = Value(accion),
       updatedAt = Value(updatedAt);
  static Insertable<OutboxData> custom({
    Expression<int>? id,
    Expression<String>? entidad,
    Expression<String>? uuid,
    Expression<String>? accion,
    Expression<String>? payload,
    Expression<String>? updatedAt,
    Expression<int>? baseServerSeq,
    Expression<int>? intentos,
    Expression<String>? estado,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entidad != null) 'entidad': entidad,
      if (uuid != null) 'uuid': uuid,
      if (accion != null) 'accion': accion,
      if (payload != null) 'payload': payload,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (baseServerSeq != null) 'base_server_seq': baseServerSeq,
      if (intentos != null) 'intentos': intentos,
      if (estado != null) 'estado': estado,
    });
  }

  OutboxCompanion copyWith({
    Value<int>? id,
    Value<String>? entidad,
    Value<String>? uuid,
    Value<String>? accion,
    Value<String?>? payload,
    Value<String>? updatedAt,
    Value<int?>? baseServerSeq,
    Value<int>? intentos,
    Value<String>? estado,
  }) {
    return OutboxCompanion(
      id: id ?? this.id,
      entidad: entidad ?? this.entidad,
      uuid: uuid ?? this.uuid,
      accion: accion ?? this.accion,
      payload: payload ?? this.payload,
      updatedAt: updatedAt ?? this.updatedAt,
      baseServerSeq: baseServerSeq ?? this.baseServerSeq,
      intentos: intentos ?? this.intentos,
      estado: estado ?? this.estado,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entidad.present) {
      map['entidad'] = Variable<String>(entidad.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (accion.present) {
      map['accion'] = Variable<String>(accion.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (baseServerSeq.present) {
      map['base_server_seq'] = Variable<int>(baseServerSeq.value);
    }
    if (intentos.present) {
      map['intentos'] = Variable<int>(intentos.value);
    }
    if (estado.present) {
      map['estado'] = Variable<String>(estado.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('id: $id, ')
          ..write('entidad: $entidad, ')
          ..write('uuid: $uuid, ')
          ..write('accion: $accion, ')
          ..write('payload: $payload, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('baseServerSeq: $baseServerSeq, ')
          ..write('intentos: $intentos, ')
          ..write('estado: $estado')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTableTable extends SyncStateTable
    with TableInfo<$SyncStateTableTable, SyncStateTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _lastProSeqMeta = const VerificationMeta(
    'lastProSeq',
  );
  @override
  late final GeneratedColumn<int> lastProSeq = GeneratedColumn<int>(
    'last_pro_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastPpclSeqMeta = const VerificationMeta(
    'lastPpclSeq',
  );
  @override
  late final GeneratedColumn<int> lastPpclSeq = GeneratedColumn<int>(
    'last_ppcl_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, lastProSeq, lastPpclSeq];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('last_pro_seq')) {
      context.handle(
        _lastProSeqMeta,
        lastProSeq.isAcceptableOrUnknown(
          data['last_pro_seq']!,
          _lastProSeqMeta,
        ),
      );
    }
    if (data.containsKey('last_ppcl_seq')) {
      context.handle(
        _lastPpclSeqMeta,
        lastPpclSeq.isAcceptableOrUnknown(
          data['last_ppcl_seq']!,
          _lastPpclSeqMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncStateTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      lastProSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_pro_seq'],
      )!,
      lastPpclSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_ppcl_seq'],
      )!,
    );
  }

  @override
  $SyncStateTableTable createAlias(String alias) {
    return $SyncStateTableTable(attachedDatabase, alias);
  }
}

class SyncStateTableData extends DataClass
    implements Insertable<SyncStateTableData> {
  final int id;
  final int lastProSeq;
  final int lastPpclSeq;
  const SyncStateTableData({
    required this.id,
    required this.lastProSeq,
    required this.lastPpclSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['last_pro_seq'] = Variable<int>(lastProSeq);
    map['last_ppcl_seq'] = Variable<int>(lastPpclSeq);
    return map;
  }

  SyncStateTableCompanion toCompanion(bool nullToAbsent) {
    return SyncStateTableCompanion(
      id: Value(id),
      lastProSeq: Value(lastProSeq),
      lastPpclSeq: Value(lastPpclSeq),
    );
  }

  factory SyncStateTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateTableData(
      id: serializer.fromJson<int>(json['id']),
      lastProSeq: serializer.fromJson<int>(json['lastProSeq']),
      lastPpclSeq: serializer.fromJson<int>(json['lastPpclSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'lastProSeq': serializer.toJson<int>(lastProSeq),
      'lastPpclSeq': serializer.toJson<int>(lastPpclSeq),
    };
  }

  SyncStateTableData copyWith({int? id, int? lastProSeq, int? lastPpclSeq}) =>
      SyncStateTableData(
        id: id ?? this.id,
        lastProSeq: lastProSeq ?? this.lastProSeq,
        lastPpclSeq: lastPpclSeq ?? this.lastPpclSeq,
      );
  SyncStateTableData copyWithCompanion(SyncStateTableCompanion data) {
    return SyncStateTableData(
      id: data.id.present ? data.id.value : this.id,
      lastProSeq: data.lastProSeq.present
          ? data.lastProSeq.value
          : this.lastProSeq,
      lastPpclSeq: data.lastPpclSeq.present
          ? data.lastPpclSeq.value
          : this.lastPpclSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateTableData(')
          ..write('id: $id, ')
          ..write('lastProSeq: $lastProSeq, ')
          ..write('lastPpclSeq: $lastPpclSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, lastProSeq, lastPpclSeq);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateTableData &&
          other.id == this.id &&
          other.lastProSeq == this.lastProSeq &&
          other.lastPpclSeq == this.lastPpclSeq);
}

class SyncStateTableCompanion extends UpdateCompanion<SyncStateTableData> {
  final Value<int> id;
  final Value<int> lastProSeq;
  final Value<int> lastPpclSeq;
  const SyncStateTableCompanion({
    this.id = const Value.absent(),
    this.lastProSeq = const Value.absent(),
    this.lastPpclSeq = const Value.absent(),
  });
  SyncStateTableCompanion.insert({
    this.id = const Value.absent(),
    this.lastProSeq = const Value.absent(),
    this.lastPpclSeq = const Value.absent(),
  });
  static Insertable<SyncStateTableData> custom({
    Expression<int>? id,
    Expression<int>? lastProSeq,
    Expression<int>? lastPpclSeq,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lastProSeq != null) 'last_pro_seq': lastProSeq,
      if (lastPpclSeq != null) 'last_ppcl_seq': lastPpclSeq,
    });
  }

  SyncStateTableCompanion copyWith({
    Value<int>? id,
    Value<int>? lastProSeq,
    Value<int>? lastPpclSeq,
  }) {
    return SyncStateTableCompanion(
      id: id ?? this.id,
      lastProSeq: lastProSeq ?? this.lastProSeq,
      lastPpclSeq: lastPpclSeq ?? this.lastPpclSeq,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (lastProSeq.present) {
      map['last_pro_seq'] = Variable<int>(lastProSeq.value);
    }
    if (lastPpclSeq.present) {
      map['last_ppcl_seq'] = Variable<int>(lastPpclSeq.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateTableCompanion(')
          ..write('id: $id, ')
          ..write('lastProSeq: $lastProSeq, ')
          ..write('lastPpclSeq: $lastPpclSeq')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SyncRecordsTable syncRecords = $SyncRecordsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $SyncStateTableTable syncStateTable = $SyncStateTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    syncRecords,
    outbox,
    syncStateTable,
  ];
}

typedef $$SyncRecordsTableCreateCompanionBuilder =
    SyncRecordsCompanion Function({
      required String entidad,
      required String uuid,
      required String payload,
      Value<int> serverSeq,
      Value<bool> isDeleted,
      Value<DateTime> fechaSincronizacion,
      Value<int> rowid,
    });
typedef $$SyncRecordsTableUpdateCompanionBuilder =
    SyncRecordsCompanion Function({
      Value<String> entidad,
      Value<String> uuid,
      Value<String> payload,
      Value<int> serverSeq,
      Value<bool> isDeleted,
      Value<DateTime> fechaSincronizacion,
      Value<int> rowid,
    });

class $$SyncRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncRecordsTable> {
  $$SyncRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverSeq => $composableBuilder(
    column: $table.serverSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fechaSincronizacion => $composableBuilder(
    column: $table.fechaSincronizacion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncRecordsTable> {
  $$SyncRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverSeq => $composableBuilder(
    column: $table.serverSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fechaSincronizacion => $composableBuilder(
    column: $table.fechaSincronizacion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncRecordsTable> {
  $$SyncRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entidad =>
      $composableBuilder(column: $table.entidad, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get serverSeq =>
      $composableBuilder(column: $table.serverSeq, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<DateTime> get fechaSincronizacion => $composableBuilder(
    column: $table.fechaSincronizacion,
    builder: (column) => column,
  );
}

class $$SyncRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncRecordsTable,
          SyncRecord,
          $$SyncRecordsTableFilterComposer,
          $$SyncRecordsTableOrderingComposer,
          $$SyncRecordsTableAnnotationComposer,
          $$SyncRecordsTableCreateCompanionBuilder,
          $$SyncRecordsTableUpdateCompanionBuilder,
          (
            SyncRecord,
            BaseReferences<_$AppDatabase, $SyncRecordsTable, SyncRecord>,
          ),
          SyncRecord,
          PrefetchHooks Function()
        > {
  $$SyncRecordsTableTableManager(_$AppDatabase db, $SyncRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entidad = const Value.absent(),
                Value<String> uuid = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> serverSeq = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> fechaSincronizacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncRecordsCompanion(
                entidad: entidad,
                uuid: uuid,
                payload: payload,
                serverSeq: serverSeq,
                isDeleted: isDeleted,
                fechaSincronizacion: fechaSincronizacion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entidad,
                required String uuid,
                required String payload,
                Value<int> serverSeq = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<DateTime> fechaSincronizacion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncRecordsCompanion.insert(
                entidad: entidad,
                uuid: uuid,
                payload: payload,
                serverSeq: serverSeq,
                isDeleted: isDeleted,
                fechaSincronizacion: fechaSincronizacion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncRecordsTable, SyncRecord>(table),
                  BaseReferences<_$AppDatabase, $SyncRecordsTable, SyncRecord>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncRecordsTable,
      SyncRecord,
      $$SyncRecordsTableFilterComposer,
      $$SyncRecordsTableOrderingComposer,
      $$SyncRecordsTableAnnotationComposer,
      $$SyncRecordsTableCreateCompanionBuilder,
      $$SyncRecordsTableUpdateCompanionBuilder,
      (
        SyncRecord,
        BaseReferences<_$AppDatabase, $SyncRecordsTable, SyncRecord>,
      ),
      SyncRecord,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  required String entidad,
  required String uuid,
  required String accion,
  Value<String?> payload,
  required String updatedAt,
  Value<int?> baseServerSeq,
  Value<int> intentos,
  Value<String> estado,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<int> id,
  Value<String> entidad,
  Value<String> uuid,
  Value<String> accion,
  Value<String?> payload,
  Value<String> updatedAt,
  Value<int?> baseServerSeq,
  Value<int> intentos,
  Value<String> estado,
});

class $$OutboxTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accion => $composableBuilder(
    column: $table.accion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseServerSeq => $composableBuilder(
    column: $table.baseServerSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intentos => $composableBuilder(
    column: $table.intentos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entidad => $composableBuilder(
    column: $table.entidad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accion => $composableBuilder(
    column: $table.accion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseServerSeq => $composableBuilder(
    column: $table.baseServerSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intentos => $composableBuilder(
    column: $table.intentos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estado => $composableBuilder(
    column: $table.estado,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entidad =>
      $composableBuilder(column: $table.entidad, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get accion =>
      $composableBuilder(column: $table.accion, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get baseServerSeq => $composableBuilder(
    column: $table.baseServerSeq,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intentos =>
      $composableBuilder(column: $table.intentos, builder: (column) => column);

  GeneratedColumn<String> get estado =>
      $composableBuilder(column: $table.estado, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
          OutboxData,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> entidad = const Value.absent(),
                Value<String> uuid = const Value.absent(),
                Value<String> accion = const Value.absent(),
                Value<String?> payload = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int?> baseServerSeq = const Value.absent(),
                Value<int> intentos = const Value.absent(),
                Value<String> estado = const Value.absent(),
              }) => OutboxCompanion(
                id: id,
                entidad: entidad,
                uuid: uuid,
                accion: accion,
                payload: payload,
                updatedAt: updatedAt,
                baseServerSeq: baseServerSeq,
                intentos: intentos,
                estado: estado,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String entidad,
                required String uuid,
                required String accion,
                Value<String?> payload = const Value.absent(),
                required String updatedAt,
                Value<int?> baseServerSeq = const Value.absent(),
                Value<int> intentos = const Value.absent(),
                Value<String> estado = const Value.absent(),
              }) => OutboxCompanion.insert(
                id: id,
                entidad: entidad,
                uuid: uuid,
                accion: accion,
                payload: payload,
                updatedAt: updatedAt,
                baseServerSeq: baseServerSeq,
                intentos: intentos,
                estado: estado,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxData>(table),
                  BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, BaseReferences<_$AppDatabase, $OutboxTable, OutboxData>),
      OutboxData,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableTableCreateCompanionBuilder =
    SyncStateTableCompanion Function({
      Value<int> id,
      Value<int> lastProSeq,
      Value<int> lastPpclSeq,
    });
typedef $$SyncStateTableTableUpdateCompanionBuilder =
    SyncStateTableCompanion Function({
      Value<int> id,
      Value<int> lastProSeq,
      Value<int> lastPpclSeq,
    });

class $$SyncStateTableTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastProSeq => $composableBuilder(
    column: $table.lastProSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPpclSeq => $composableBuilder(
    column: $table.lastPpclSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastProSeq => $composableBuilder(
    column: $table.lastProSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPpclSeq => $composableBuilder(
    column: $table.lastPpclSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTableTable> {
  $$SyncStateTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get lastProSeq => $composableBuilder(
    column: $table.lastProSeq,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPpclSeq => $composableBuilder(
    column: $table.lastPpclSeq,
    builder: (column) => column,
  );
}

class $$SyncStateTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTableTable,
          SyncStateTableData,
          $$SyncStateTableTableFilterComposer,
          $$SyncStateTableTableOrderingComposer,
          $$SyncStateTableTableAnnotationComposer,
          $$SyncStateTableTableCreateCompanionBuilder,
          $$SyncStateTableTableUpdateCompanionBuilder,
          (
            SyncStateTableData,
            BaseReferences<
              _$AppDatabase,
              $SyncStateTableTable,
              SyncStateTableData
            >,
          ),
          SyncStateTableData,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableTableManager(
    _$AppDatabase db,
    $SyncStateTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> lastProSeq = const Value.absent(),
                Value<int> lastPpclSeq = const Value.absent(),
              }) => SyncStateTableCompanion(
                id: id,
                lastProSeq: lastProSeq,
                lastPpclSeq: lastPpclSeq,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> lastProSeq = const Value.absent(),
                Value<int> lastPpclSeq = const Value.absent(),
              }) => SyncStateTableCompanion.insert(
                id: id,
                lastProSeq: lastProSeq,
                lastPpclSeq: lastPpclSeq,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTableTable, SyncStateTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncStateTableTable,
                    SyncStateTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTableTable,
      SyncStateTableData,
      $$SyncStateTableTableFilterComposer,
      $$SyncStateTableTableOrderingComposer,
      $$SyncStateTableTableAnnotationComposer,
      $$SyncStateTableTableCreateCompanionBuilder,
      $$SyncStateTableTableUpdateCompanionBuilder,
      (
        SyncStateTableData,
        BaseReferences<_$AppDatabase, $SyncStateTableTable, SyncStateTableData>,
      ),
      SyncStateTableData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SyncRecordsTableTableManager get syncRecords =>
      $$SyncRecordsTableTableManager(_db, _db.syncRecords);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$SyncStateTableTableTableManager get syncStateTable =>
      $$SyncStateTableTableTableManager(_db, _db.syncStateTable);
}
