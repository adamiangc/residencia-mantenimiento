-- =========================================================
-- residencia_ppcl.db — Esquema PPCL (RD 487/2022, RD 3/2023)
-- v2.0 · Diciembre 2026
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

-- ---------- Registros PPCL (todos sincronizables) ----------
-- Nota: Medidas y Firma se almacenan como TEXT (JSON / base64).
-- PuntoMuestreoUuid referencia PuntosMuestreo de residencia_pro.db (sin FK).

CREATE TABLE IF NOT EXISTS PpclPuntosTerminales (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Fecha             TEXT NOT NULL,
    TFria             REAL,
    TCal              REAL,
    Cloro             REAL,
    Estado            TEXT,
    Observaciones     TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclAperturaSemanal (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Semana            INTEGER,
    Fecha             TEXT NOT NULL,
    Observaciones     TEXT,
    Medidas           TEXT,
    PuntosAbiertos    TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclPurgaAcumulador (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Semana            INTEGER,
    Fecha             TEXT NOT NULL,
    Observaciones     TEXT,
    Medidas           TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclTurbidez (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Semana            INTEGER,
    Fecha             TEXT NOT NULL,
    TurbidezFria      REAL,
    TurbidezCal       REAL,
    Medidas           TEXT,
    PuntoRevisado     TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclCloroPh (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Fecha             TEXT NOT NULL,
    Cloro             REAL,
    Ph                REAL,
    Medidas           TEXT,
    PuntoRevisado     TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclPurgaMensual (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Fecha             TEXT NOT NULL,
    Observaciones     TEXT,
    Medidas           TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclDepositosAfch (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Semana            INTEGER,
    Fecha             TEXT NOT NULL,
    Temperatura       REAL,
    Deposito          TEXT,
    Medidas           TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclAcumuladorRetorno (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Fecha             TEXT NOT NULL,
    Acumulador        REAL,
    Retorno           REAL,
    Medidas           TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS PpclIncendios (
    Id                INTEGER PRIMARY KEY AUTOINCREMENT,
    Uuid              TEXT NOT NULL UNIQUE,
    PuntoMuestreoUuid TEXT NOT NULL,
    Fecha             TEXT NOT NULL,
    Temperatura       REAL,
    Cloro             REAL,
    Ph                REAL,
    Medidas           TEXT,
    Estado            TEXT,
    Firma             TEXT,
    Mes               TEXT,
    FechaCreacion     TEXT NOT NULL,
    FechaModificacion TEXT NOT NULL,
    CreadoPor         TEXT,
    ModificadoPor     TEXT,
    IsDeleted         INTEGER NOT NULL DEFAULT 0,
    DeletedAt         TEXT,
    ServerSeq         INTEGER NOT NULL DEFAULT 0
);