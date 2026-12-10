-- =========================================================
-- Datos iniciales — ejecutar sobre ambas BD
-- Ejecutar con: sqlite3 data/residencia_pro.db < scripts/db/03_seed.sql
-- =========================================================

INSERT OR IGNORE INTO TiposUbicacion(Nombre) VALUES
    ('Habitación'), ('Zona común'), ('Sala técnica'),
    ('Baño'), ('Cocina'), ('Almacén');

INSERT OR IGNORE INTO Configuracion(Clave, Valor) VALUES
    ('Version', '2.0.0'),
    ('UltimaSincronizacion', '');