-- =========================================================
-- residencia_pro.db — Esquema de mantenimiento
-- v2.0 · Diciembre 2026
-- Ejecutar con: sqlite3 data/residencia_pro.db < scripts/db/01_pro_schema.sql
-- =========================================================

PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
PRAGMA foreign_keys = ON;
PRAGMA wal_autocheckpoint = 1000;

-- ---------- Infraestructura de sincronización ----------
CREATE TABLE IF NOT EXISTS sync_seq (
    name  TEXT PRIMARY KEY,
    value INTEGER NOT NULL
);
INSERT OR IGNORE INTO sync_seq(name, value) VALUES ('global', 0);

CREATE TABLE IF NOT EXISTS Borrados (
    SyncId       TEXT PRIMARY KEY,
    Entidad      TEXT NOT NULL,
    Uuid         TEXT NOT NULL,
    FechaBorrado TEXT NOT NULL,
    ServerSeq    INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS ix_borrados_ent_uuid ON Borrados(Entidad, Uuid);
CREATE INDEX IF NOT EXISTS ix_borrados_seq      ON Borrados(ServerSeq);

-- ---------- Catálogos (no sincronizables) ----------
CREATE TABLE IF NOT EXISTS TiposUbicacion (
    Nombre TEXT PRIMARY KEY
);

CREATE TABLE IF NOT EXISTS Configuracion (
    Clave TEXT PRIMARY KEY,
    Valor TEXT
);

-- ---------- Entidades sincronizables ----------
CREATE TABLE IF NOT EXISTS Usuarios (
    Id                    INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid                  TEXT NOT NULL UNIQUE,
    Username              TEXT NOT NULL UNIQUE,
    PasswordHash          TEXT NOT NULL,
    Rol                   TEXT NOT NULL CHECK (Rol IN ('Administrador','Tecnico','Consulta')),
    Activo                INTEGER NOT NULL DEFAULT 1,
    DebeCambiarPassword   INTEGER NOT NULL DEFAULT 0,
    FechaCreacion         TEXT NOT NULL,
    FechaModificacion     TEXT NOT NULL,
    CreadoPor             TEXT,
    ModificadoPor         TEXT,
    IsDeleted             INTEGER NOT NULL DEFAULT 0,
    DeletedAt             TEXT,
    ServerSeq             INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Ubicaciones (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Nombre            TEXT NOT NULL UNIQUE,
    Planta            TEXT,
    Tipo              TEXT,
    Semaforo          TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Mantenimientos (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    UbicacionUuid     TEXT NOT NULL,
    Descripcion       TEXT NOT NULL,
    Fecha             TEXT,
    FechaProgramada   TEXT,
    Tecnico           TEXT,
    Urgente           INTEGER NOT NULL DEFAULT 0,
    Estado            TEXT NOT NULL,
    Tipo              TEXT NOT NULL CHECK (Tipo IN ('Preventivo','Correctivo')),
    Categoria         TEXT,
    RecordatorioUuid  TEXT,
    FinalizadoDesde   TEXT,
    MotivoRechazo     TEXT,
    PausadoHasta      TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS ix_mant_estado_fecha ON Mantenimientos(Estado, FechaProgramada);
CREATE INDEX IF NOT EXISTS ix_mant_ubicacion    ON Mantenimientos(UbicacionUuid);

CREATE TABLE IF NOT EXISTS Recordatorios (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Fecha             TEXT,
    UbicacionUuid     TEXT NOT NULL,
    Tipo              TEXT,
    Periodicidad      TEXT,
    Descripcion       TEXT,
    Activo            INTEGER NOT NULL DEFAULT 1,
    PausadoHasta      TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Repuestos (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Codigo            TEXT NOT NULL UNIQUE,
    Nombre            TEXT NOT NULL,
    Stock             INTEGER NOT NULL DEFAULT 0,
    Minimo            INTEGER NOT NULL DEFAULT 0,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Productos (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Codigo            TEXT NOT NULL UNIQUE,
    Descripcion       TEXT NOT NULL,
    Stock             INTEGER NOT NULL DEFAULT 0,
    Minimo            INTEGER NOT NULL DEFAULT 0,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Contactos (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Nombre            TEXT NOT NULL,
    Empresa           TEXT,
    Telefono          TEXT,
    Email             TEXT,
    Notas             TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PuntosMuestreo (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Nombre            TEXT NOT NULL,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS Notas (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    Titulo            TEXT NOT NULL,
    Descripcion       TEXT,
    Fecha             TEXT,
    Hora              TEXT,
    Prioridad         TEXT NOT NULL DEFAULT 'media'
                      CHECK (Prioridad IN ('baja','media','alta')),
    UbicacionUuid     TEXT,
    Completada        INTEGER NOT NULL DEFAULT 0,
    PausadoHasta      TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

-- ---------- Dependientes / historial (no sincronizables) ----------
CREATE TABLE IF NOT EXISTS RepuestosUsados (
    Id               INTEGER PRIMARY KEY AUTOINCREMENT,
    MantenimientoUuid TEXT NOT NULL,
    RepuestoUuid     TEXT NOT NULL,
    Cantidad         INTEGER NOT NULL DEFAULT 1
);
CREATE INDEX IF NOT EXISTS ix_rusados_mant ON RepuestosUsados(MantenimientoUuid);

CREATE TABLE IF NOT EXISTS NotasHistorial (
    Id          INTEGER PRIMARY KEY AUTOINCREMENT,
    NotaUuid    TEXT NOT NULL,
    Titulo      TEXT,
    Accion      TEXT NOT NULL,
    FechaAccion TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS Historial (
    Id        INTEGER PRIMARY KEY AUTOINCREMENT,
    FechaHora TEXT NOT NULL,
    Accion    TEXT NOT NULL,
    Entidad   TEXT NOT NULL,
    EntidadId TEXT,
    Detalle   TEXT
);
CREATE INDEX IF NOT EXISTS ix_hist_entidad ON Historial(Entidad, EntidadId, FechaHora);