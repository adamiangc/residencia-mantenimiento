using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class PuntoMuestreoRepository : IPuntoMuestreoRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public PuntoMuestreoRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<(IReadOnlyList<PuntoMuestreo> items, long total)> GetPagedAsync(
        PagedQuery p, string? search, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (!string.IsNullOrWhiteSpace(search)) where.Add("Nombre LIKE @search");
        var whereSql = "WHERE " + string.Join(" AND ", where);
        string? searchParam = string.IsNullOrWhiteSpace(search) ? null : $"%{search}%";

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM PuntosMuestreo {whereSql}", new { search = searchParam });
        var items = await conn.QueryAsync<PuntoMuestreo>(
            $"""
             SELECT * FROM PuntosMuestreo {whereSql}
             ORDER BY Nombre LIMIT @take OFFSET @skip
             """,
            new { search = searchParam, take = p.PageSize, skip = p.Offset });
        return (items.ToList(), total);
    }

    public async Task<PuntoMuestreo?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<PuntoMuestreo>(
            "SELECT * FROM PuntosMuestreo WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<PuntoMuestreo> InsertAsync(PuntoMuestreo pm, string actor, CancellationToken ct = default)
    {
        pm.ServerSeq = _clock.NextPro();
        pm.FechaCreacion = pm.FechaModificacion = DateTime.UtcNow.ToString("O");
        pm.CreadoPor = pm.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        pm.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO PuntosMuestreo
              (Uuid, Nombre, FechaCreacion, FechaModificacion,
               CreadoPor, ModificadoPor, IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Nombre, @FechaCreacion, @FechaModificacion,
               @CreadoPor, @ModificadoPor, 0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, pm);
        return pm;
    }

    public async Task<PuntoMuestreo> UpdateAsync(PuntoMuestreo pm, string actor, CancellationToken ct = default)
    {
        pm.ServerSeq = _clock.NextPro();
        pm.FechaModificacion = DateTime.UtcNow.ToString("O");
        pm.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE PuntosMuestreo SET Nombre = @Nombre,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, pm);
        if (rows == 0) throw ApiException.NotFound("PUNTO_NOT_FOUND", "Punto de muestreo no encontrado.");
        return pm;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");
        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE PuntosMuestreo SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("PUNTO_NOT_FOUND", "Punto de muestreo no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'PuntosMuestreo', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);
        tx.Commit();
    }
}