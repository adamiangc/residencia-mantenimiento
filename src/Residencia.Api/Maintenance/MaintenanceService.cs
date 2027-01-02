using Dapper;
using System.Text.Json;
using Residencia.Api.Data;

namespace Residencia.Api.Maintenance;

/// <summary>Tombstones (Borrados) archivados y eliminados de la BD.</summary>
public sealed record PurgeResult(
    int ProBorradosEliminados,
    int PpclBorradosEliminados,
    string? ArchiveFile);

public interface IMaintenanceService
{
    /// <summary>
    /// Purga tombstones (Borrados) con FechaBorrado < now - daysOld.
    /// Los archiva a un JSON antes de eliminarlos. No toca las tablas de
    /// entidad (IsDeleted=1 se queda como marcador).
    /// </summary>
    Task<PurgeResult> PurgeTombstonesAsync(int daysOld = 730, CancellationToken ct = default);
}

public sealed class MaintenanceService : IMaintenanceService
{
    private readonly IDatabaseService _db;
    private readonly ILogger<MaintenanceService> _logger;
    private readonly string _archiveDir;

    public MaintenanceService(IDatabaseService db, ILogger<MaintenanceService> logger)
    {
        _db = db;
        _logger = logger;
        _archiveDir = Path.GetFullPath(Path.Combine(
            Path.GetDirectoryName(db.ProPath)!, "..", "archive"));
        Directory.CreateDirectory(_archiveDir);
    }

    public async Task<PurgeResult> PurgeTombstonesAsync(int daysOld = 730, CancellationToken ct = default)
    {
        var cutoff = DateTime.UtcNow.AddDays(-daysOld).ToString("O");
        var archived = new List<ArchivedTombstone>();

        int proCount = 0;
        using (var conn = _db.CreateProConnection())
        {
            var rows = (await conn.QueryAsync(new CommandDefinition(
                """
                SELECT SyncId, Entidad, Uuid, FechaBorrado, ServerSeq
                  FROM Borrados
                 WHERE FechaBorrado < @cutoff;
                """,
                new { cutoff }, cancellationToken: ct))).ToList();

            foreach (var r in rows)
            {
                var d = (IDictionary<string, object?>)r;
                archived.Add(new ArchivedTombstone(
                    "pro",
                    d["SyncId"]?.ToString(),
                    d["Entidad"]?.ToString(),
                    d["Uuid"]?.ToString(),
                    d["FechaBorrado"]?.ToString(),
                    d["ServerSeq"]?.ToString()));
            }

            if (rows.Count > 0)
            {
                proCount = await conn.ExecuteAsync(new CommandDefinition(
                    "DELETE FROM Borrados WHERE FechaBorrado < @cutoff;",
                    new { cutoff }, cancellationToken: ct));
            }
        }

        int ppclCount = 0;
        using (var conn = _db.CreatePpclConnection())
        {
            var rows = (await conn.QueryAsync(new CommandDefinition(
                """
                SELECT SyncId, Entidad, Uuid, FechaBorrado, ServerSeq
                  FROM Borrados
                 WHERE FechaBorrado < @cutoff;
                """,
                new { cutoff }, cancellationToken: ct))).ToList();

            foreach (var r in rows)
            {
                var d = (IDictionary<string, object?>)r;
                archived.Add(new ArchivedTombstone(
                    "ppcl",
                    d["SyncId"]?.ToString(),
                    d["Entidad"]?.ToString(),
                    d["Uuid"]?.ToString(),
                    d["FechaBorrado"]?.ToString(),
                    d["ServerSeq"]?.ToString()));
            }

            if (rows.Count > 0)
            {
                ppclCount = await conn.ExecuteAsync(new CommandDefinition(
                    "DELETE FROM Borrados WHERE FechaBorrado < @cutoff;",
                    new { cutoff }, cancellationToken: ct));
            }
        }

        string? archiveFile = null;
        if (archived.Count > 0)
        {
            archiveFile = Path.Combine(_archiveDir,
                $"borrados_{DateTime.UtcNow:yyyyMMdd_HHmmss_fff}.json");
            await File.WriteAllTextAsync(archiveFile,
                JsonSerializer.Serialize(archived, new JsonSerializerOptions
                {
                    WriteIndented = true
                }), ct);
        }

        _logger.LogInformation(
            "Purga tombstones > {Days}d: pro={Pro} ppcl={Ppcl} archive={File}",
            daysOld, proCount, ppclCount, archiveFile ?? "(ninguno)");

        return new PurgeResult(proCount, ppclCount, archiveFile);
    }

    private sealed record ArchivedTombstone(
        string Db,
        string? SyncId,
        string? Entidad,
        string? Uuid,
        string? FechaBorrado,
        string? ServerSeq);
}