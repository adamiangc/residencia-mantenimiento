using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class UbicacionRepository : IUbicacionRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;

    public UbicacionRepository(IDatabaseService db, ISyncClock clock)
    {
        _db = db;
        _clock = clock;
    }

    public async Task<(IReadOnlyList<Ubicacion> items, long total)> GetPagedAsync(
        PagedQuery p, string? tipo, string? semaforo, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (!string.IsNullOrEmpty(tipo)) where.Add("Tipo = @tipo");
        if (!string.IsNullOrEmpty(semaforo)) where.Add("Semaforo = @semaforo");
        var whereSql = "WHERE " + string.Join(" AND ", where);

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Ubicaciones {whereSql}", new { tipo, semaforo });

        var items = await conn.QueryAsync<Ubicacion>(
            $"""
             SELECT * FROM Ubicaciones {whereSql}
             ORDER BY Nombre
             LIMIT @take OFFSET @skip
             """,
            new { tipo, semaforo, take = p.PageSize, skip = p.Offset });

        return (items.ToList(), total);
    }

    public async Task<Ubicacion?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Ubicacion>(
            "SELECT * FROM Ubicaciones WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Ubicacion> InsertAsync(Ubicacion u, string actor, CancellationToken ct = default)
    {
        u.ServerSeq = _clock.NextPro();
        u.FechaCreacion = u.FechaModificacion = DateTime.UtcNow.ToString("O");
        u.CreadoPor = u.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        u.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Ubicaciones
              (Uuid, Nombre, Planta, Tipo, Semaforo,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Nombre, @Planta, @Tipo, @Semaforo,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, u);
        return u;
    }

    public async Task<Ubicacion> UpdateAsync(Ubicacion u, string actor, CancellationToken ct = default)
    {
        u.ServerSeq = _clock.NextPro();
        u.FechaModificacion = DateTime.UtcNow.ToString("O");
        u.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Ubicaciones SET
              Nombre = @Nombre, Planta = @Planta, Tipo = @Tipo, Semaforo = @Semaforo,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, u);
        if (rows == 0) throw ApiException.NotFound("UBICACION_NOT_FOUND", "Ubicación no encontrada.");
        return u;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Ubicaciones SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("UBICACION_NOT_FOUND", "Ubicación no encontrada.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Ubicaciones', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);

        tx.Commit();
    }
}