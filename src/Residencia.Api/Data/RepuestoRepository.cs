using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class RepuestoRepository : IRepuestoRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public RepuestoRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<(IReadOnlyList<Repuesto> items, long total)> GetPagedAsync(
        PagedQuery p, bool? bajoMinimo, string? search, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (bajoMinimo == true) where.Add("Stock <= Minimo");
        if (!string.IsNullOrWhiteSpace(search)) where.Add("(Codigo LIKE @search OR Nombre LIKE @search)");
        var whereSql = "WHERE " + string.Join(" AND ", where);
        string? searchParam = string.IsNullOrWhiteSpace(search) ? null : $"%{search}%";

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Repuestos {whereSql}", new { search = searchParam });

        var items = await conn.QueryAsync<Repuesto>(
            $"""
             SELECT * FROM Repuestos {whereSql}
             ORDER BY Nombre LIMIT @take OFFSET @skip
             """,
            new { search = searchParam, take = p.PageSize, skip = p.Offset });

        return (items.ToList(), total);
    }

    public async Task<Repuesto?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Repuesto>(
            "SELECT * FROM Repuestos WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Repuesto?> GetByCodigoAsync(string codigo, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Repuesto>(
            "SELECT * FROM Repuestos WHERE Codigo = @codigo AND IsDeleted = 0", new { codigo });
    }

    public async Task<Repuesto> InsertAsync(Repuesto r, string actor, CancellationToken ct = default)
    {
        r.ServerSeq = _clock.NextPro();
        r.FechaCreacion = r.FechaModificacion = DateTime.UtcNow.ToString("O");
        r.CreadoPor = r.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        r.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Repuestos
              (Uuid, Codigo, Nombre, Stock, Minimo,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Codigo, @Nombre, @Stock, @Minimo,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, r);
        return r;
    }

    public async Task<Repuesto> UpdateAsync(Repuesto r, string actor, CancellationToken ct = default)
    {
        r.ServerSeq = _clock.NextPro();
        r.FechaModificacion = DateTime.UtcNow.ToString("O");
        r.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Repuestos SET Codigo = @Codigo, Nombre = @Nombre,
              Stock = @Stock, Minimo = @Minimo,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, r);
        if (rows == 0) throw ApiException.NotFound("REPUESTO_NOT_FOUND", "Repuesto no encontrado.");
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
            UPDATE Repuestos SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("REPUESTO_NOT_FOUND", "Repuesto no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Repuestos', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);
        tx.Commit();
    }
}