using System.IO.Compression;
using System.Text.Json;
using Microsoft.Data.Sqlite;
using Residencia.Api.Contracts;
using Residencia.Api.Data;

namespace Residencia.Api.Backups;

public sealed class BackupService : IBackupService
{
    private readonly IDatabaseService _db;
    private readonly ILogger<BackupService> _logger;
    private static readonly SemaphoreSlim _gate = new(1, 1);
    private static readonly JsonSerializerOptions _jsonOpts = new(JsonSerializerDefaults.Web);
    private readonly string _backupDir;

    public BackupService(IDatabaseService db, ILogger<BackupService> logger)
    {
        _db = db;
        _logger = logger;
        _backupDir = Path.GetFullPath(Path.Combine(
            Path.GetDirectoryName(db.ProPath)!, "..", "backups"));
        Directory.CreateDirectory(_backupDir);
    }

    // ==================================================================
    // CREAR
    // ==================================================================
    public async Task<string> CreateAsync(string actor, CancellationToken ct = default)
    {
        await _gate.WaitAsync(ct);
        try { return await CreateInternalAsync(actor, ct, "residencia"); }
        finally { _gate.Release(); }
    }

    private async Task<string> CreateInternalAsync(string actor, CancellationToken ct, string prefijo = "residencia")
    {
        var nombre = $"{prefijo}_{DateTime.UtcNow:yyyyMMdd_HHmmss_fff}_{Guid.NewGuid():N}.zip";
        var zipPath = Path.Combine(_backupDir, nombre);
        var tempDir = Path.Combine(Path.GetTempPath(),
            "residencia_bk_" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(tempDir);

        try
        {
            // Snapshots consistentes vía SQLite BackupDatabase (aplica WAL).
            var proSnap = Path.Combine(tempDir, "residencia_pro.db");
            var ppclSnap = Path.Combine(tempDir, "residencia_ppcl.db");

            // Pooling=False: al salir del using se cierra de verdad el fichero,
            // sin dejarlo retenido por el pool de conexiones.
            static string NoPool(string path)
                => new SqliteConnectionStringBuilder
                {
                    DataSource = path,
                    Pooling = false,
                }.ToString();


            using (var src = _db.CreateProConnection())
            using (var dst = new SqliteConnection(NoPool(proSnap)))
            {
                dst.Open();
                src.BackupDatabase(dst);
                dst.Close();                // liberar fichero inmediatamente
            }
            SqliteConnection.ClearPool(new SqliteConnection(NoPool(proSnap)));

            using (var src = _db.CreatePpclConnection())
            using (var dst = new SqliteConnection(NoPool(ppclSnap)))
            {
                dst.Open();
                src.BackupDatabase(dst);
                dst.Close();
            }
            SqliteConnection.ClearPool(new SqliteConnection(NoPool(ppclSnap)));

            var ficheros = new[] { proSnap, ppclSnap };
            var manifest = new
            {
                version = "2.0",
                creadoPor = actor,
                fechaUtc = DateTime.UtcNow.ToString("O"),
                ficheros = ficheros.Select(Path.GetFileName).ToArray()
            };

            using (var zip = ZipFile.Open(zipPath, ZipArchiveMode.Create))
            {
                foreach (var f in ficheros)
                    zip.CreateEntryFromFile(f, Path.GetFileName(f), CompressionLevel.Optimal);

                var entry = zip.CreateEntry("manifest.json", CompressionLevel.Optimal);
                await using var s = entry.Open();
                await JsonSerializer.SerializeAsync(s, manifest, _jsonOpts, ct);
            }

            _logger.LogInformation("Backup creado: {Nombre}", nombre);
            PurgeOldBackups();
            return nombre;
        }
        catch
        {
            TryDelete(zipPath);
            throw;
        }
        finally
        {
            try { Directory.Delete(tempDir, recursive: true); } catch { }
        }


    }

    // ==================================================================
    // LISTAR
    // ==================================================================
    public IReadOnlyList<BackupInfo> List()
    {
        if (!Directory.Exists(_backupDir)) return Array.Empty<BackupInfo>();
        return Directory.GetFiles(_backupDir, "residencia_*.zip")
            .Select(p => new FileInfo(p))
            .OrderByDescending(f => f.LastWriteTimeUtc)
            .Select(f => new BackupInfo(f.Name, f.Length, f.LastWriteTimeUtc))
            .ToList();
    }

    // ==================================================================
    // RESTAURAR
    // ==================================================================
    public async Task RestoreAsync(string nombre, string actor, CancellationToken ct = default)
    {
        var zipPath = GetPath(nombre);
        if (!File.Exists(zipPath))
            throw ApiException.NotFound("BACKUP_NOT_FOUND", "El backup no existe.");

        await _gate.WaitAsync(ct);
        try
        {
            // 1) Backup automático del estado actual (sin volver a pedir el gate)
            var safety = await CreateInternalAsync(actor, ct, "residencia_antes_restore");
            _logger.LogWarning("Backup de seguridad antes de restore: {Safety}", safety);
            // 2) Cerrar pools de SQLite para liberar los ficheros
            SqliteConnection.ClearAllPools();
            await Task.Delay(100, ct);

            // 3) Extraer a temp y sustituir BD
            var tempDir = Path.Combine(Path.GetTempPath(),
                "residencia_restore_" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(tempDir);

            try
            {
                ZipFile.ExtractToDirectory(zipPath, tempDir, overwriteFiles: true);

                var proBackup = Path.Combine(tempDir, "residencia_pro.db");
                var ppclBackup = Path.Combine(tempDir, "residencia_ppcl.db");
                if (!File.Exists(proBackup) || !File.Exists(ppclBackup))
                    throw ApiException.BadRequest("BACKUP_INVALID",
                        "El backup no contiene residencia_pro.db o residencia_ppcl.db.");

                // Borrar WAL/SHM del estado actual (pertenecen a la BD vieja)
                TryDelete(_db.ProPath + "-wal");
                TryDelete(_db.ProPath + "-shm");
                TryDelete(_db.PpclPath + "-wal");
                TryDelete(_db.PpclPath + "-shm");

                // Forzar liberación de handles: GC + delay
                GC.Collect();
                GC.WaitForPendingFinalizers();
                await Task.Delay(300, ct);

                CopyWithRetry(proBackup, _db.ProPath);
                CopyWithRetry(ppclBackup, _db.PpclPath);


                _logger.LogWarning(
                    "Restore completado desde {Nombre} por {Actor}", nombre, actor);
            }
            finally
            {
                try { Directory.Delete(tempDir, recursive: true); } catch { }
            }
        }
        finally { _gate.Release(); }
    }

    // ==================================================================
    public string GetPath(string nombre)
    {
        if (string.IsNullOrWhiteSpace(nombre))
            throw ApiException.BadRequest("BACKUP_NOMBRE_INVALIDO", "Nombre vacío.");
        if (nombre.Contains("..") || nombre.Contains('/') || nombre.Contains('\\'))
            throw ApiException.BadRequest("BACKUP_NOMBRE_INVALIDO",
                "El nombre contiene caracteres no permitidos.");
        if (!nombre.EndsWith(".zip", StringComparison.OrdinalIgnoreCase))
            throw ApiException.BadRequest("BACKUP_NOMBRE_INVALIDO", "Debe terminar en .zip.");
        return Path.Combine(_backupDir, nombre);
    }

    private static void TryDelete(string path)
    {
        try { if (File.Exists(path)) File.Delete(path); } catch { }
    }

    private static void CopyWithRetry(string source, string dest,
    int attempts = 15, int delayMs = 300)
    {
        for (int i = 0; i < attempts; i++)
        {
            try
            {
                File.Copy(source, dest, overwrite: true);
                return;
            }
            catch (IOException) when (i < attempts - 1)
            {
                Thread.Sleep(delayMs);
            }
        }
    }

    private const int MaxBackups = 20;

    private void PurgeOldBackups()
    {
        try
        {
            var normales = List()
                .Where(b => !b.Nombre.StartsWith("residencia_antes_restore_",
                    StringComparison.OrdinalIgnoreCase))
                .OrderByDescending(b => b.FechaUtc)
                .ToList();

            foreach (var old in normales.Skip(MaxBackups))
            {
                TryDelete(Path.Combine(_backupDir, old.Nombre));
                _logger.LogInformation("Backup antiguo purgado: {Nombre}", old.Nombre);
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error purgando backups antiguos");
        }
    }
}