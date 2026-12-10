using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class RecordatorioRepository : IRecordatorioRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;

    public RecordatorioRepository(IDatabaseService db, ISyncClock clock)
    {
        _db = db;
        _clock = clock;
    }

    public async Task<(IReadOnlyList<Recordatorio> items, long total)> GetPagedAsync(
        PagedQuery p, bool? activo, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (activo.HasValue) where.Add("Activo = @activo");
        var whereSql = "WHERE " + string.Join(" AND ", where);

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Recordatorios {whereSql}", new { activo });

        var items = await conn.QueryAsync<Recordatorio>(
            $"""
             SELECT * FROM Recordatorios {whereSql}
             ORDER BY Fecha DESC, FechaCreacion DESC
             LIMIT @take OFFSET @skip
             """,
            new { activo, take = p.PageSize, skip = p.Offset });

        return (items.ToList(), total);
    }

    public async Task<Recordatorio?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Recordatorio>(
            "SELECT * FROM Recordatorios WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Recordatorio> InsertAsync(Recordatorio r, string actor, CancellationToken ct = default)
    {
        r.ServerSeq = _clock.NextPro();
        r.FechaCreacion = r.FechaModificacion = DateTime.UtcNow.ToString("O");
        r.CreadoPor = r.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        r.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Recordatorios
              (Uuid, Fecha, UbicacionUuid, Tipo, Periodicidad, Descripcion,
               Activo, PausadoHasta, FechaCreacion, FechaModificacion,
               CreadoPor, ModificadoPor, IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Fecha, @UbicacionUuid, @Tipo, @Periodicidad, @Descripcion,
               @Activo, @PausadoHasta, @FechaCreacion, @FechaModificacion,
               @CreadoPor, @ModificadoPor, 0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, r);
        return r;
    }

    public async Task<Recordatorio> UpdateAsync(Recordatorio r, string actor, CancellationToken ct = default)
    {
        r.ServerSeq = _clock.NextPro();
        r.FechaModificacion = DateTime.UtcNow.ToString("O");
        r.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Recordatorios SET
              Fecha = @Fecha, UbicacionUuid = @UbicacionUuid, Tipo = @Tipo,
              Periodicidad = @Periodicidad, Descripcion = @Descripcion,
              Activo = @Activo, PausadoHasta = @PausadoHasta,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, r);
        if (rows == 0) throw ApiException.NotFound("REC_NOT_FOUND", "Recordatorio no encontrado.");
        return r;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Recordatorios SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("REC_NOT_FOUND", "Recordatorio no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Recordatorios', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);

        tx.Commit();
    }
}