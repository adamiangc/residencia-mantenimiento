using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class NotaRepository : INotaRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public NotaRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<(IReadOnlyList<Nota> items, long total)> GetPagedAsync(
        PagedQuery p, bool? completada, string? prioridad, string? ubicacionUuid,
        CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (completada.HasValue) where.Add("Completada = @completada");
        if (!string.IsNullOrWhiteSpace(prioridad)) where.Add("Prioridad = @prioridad");
        if (!string.IsNullOrWhiteSpace(ubicacionUuid)) where.Add("UbicacionUuid = @ubicacionUuid");
        var whereSql = "WHERE " + string.Join(" AND ", where);

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Notas {whereSql}",
            new { completada, prioridad, ubicacionUuid });
        var items = await conn.QueryAsync<Nota>(
            $"""
             SELECT * FROM Notas {whereSql}
             ORDER BY Completada, Prioridad DESC, Fecha DESC, FechaCreacion DESC
             LIMIT @take OFFSET @skip
             """,
            new { completada, prioridad, ubicacionUuid, take = p.PageSize, skip = p.Offset });
        return (items.ToList(), total);
    }

    public async Task<Nota?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Nota>(
            "SELECT * FROM Notas WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Nota> InsertAsync(Nota n, string actor, CancellationToken ct = default)
    {
        n.ServerSeq = _clock.NextPro();
        n.FechaCreacion = n.FechaModificacion = DateTime.UtcNow.ToString("O");
        n.CreadoPor = n.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        n.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Notas
              (Uuid, Titulo, Descripcion, Fecha, Hora, Prioridad, UbicacionUuid,
               Completada, PausadoHasta,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Titulo, @Descripcion, @Fecha, @Hora, @Prioridad, @UbicacionUuid,
               @Completada, @PausadoHasta,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, n);
        return n;
    }

    public async Task<Nota> UpdateAsync(Nota n, string actor, CancellationToken ct = default)
    {
        n.ServerSeq = _clock.NextPro();
        n.FechaModificacion = DateTime.UtcNow.ToString("O");
        n.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Notas SET Titulo = @Titulo, Descripcion = @Descripcion,
              Fecha = @Fecha, Hora = @Hora, Prioridad = @Prioridad,
              UbicacionUuid = @UbicacionUuid, Completada = @Completada,
              PausadoHasta = @PausadoHasta,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, n);
        if (rows == 0) throw ApiException.NotFound("NOTA_NOT_FOUND", "Nota no encontrada.");
        return n;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");
        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Notas SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("NOTA_NOT_FOUND", "Nota no encontrada.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Notas', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);
        tx.Commit();
    }
}