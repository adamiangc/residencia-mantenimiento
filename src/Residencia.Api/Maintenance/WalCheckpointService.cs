using Microsoft.Data.Sqlite;
using Residencia.Api.Data;

namespace Residencia.Api.Maintenance;

/// <summary>
/// Checkpoint WAL semanal (PARTE 9). Trunca el WAL a 0 bytes cada 7 días.
/// Primera ejecución 1 min después del arranque para cubrir reinicios.
/// </summary>
public sealed class WalCheckpointService : BackgroundService
{
    private readonly IDatabaseService _db;
    private readonly ILogger<WalCheckpointService> _logger;
    private static readonly TimeSpan Intervalo = TimeSpan.FromDays(7);
    private static readonly TimeSpan EsperaInicial = TimeSpan.FromMinutes(1);

    public WalCheckpointService(IDatabaseService db, ILogger<WalCheckpointService> logger)
    {
        _db = db;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // Primera pasada: 1 min tras arrancar
        try { await Task.Delay(EsperaInicial, stoppingToken); }
        catch (OperationCanceledException) { return; }

        while (!stoppingToken.IsCancellationRequested)
        {
            RunCheckpoint();
            try { await Task.Delay(Intervalo, stoppingToken); }
            catch (OperationCanceledException) { break; }
        }
    }

    private void RunCheckpoint()
    {
        try
        {
            Checkpoint(_db.CreateProConnection(), "pro");
            Checkpoint(_db.CreatePpclConnection(), "ppcl");
            _logger.LogInformation("Checkpoint WAL completado (pro + ppcl)");
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error en checkpoint WAL");
        }
    }

    private static void Checkpoint(SqliteConnection conn, string etiqueta)
    {
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "PRAGMA wal_checkpoint(TRUNCATE);";
            cmd.ExecuteNonQuery();
        }
        finally
        {
            conn.Dispose();
        }
    }
}