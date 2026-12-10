using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class ProductoRepository : IProductoRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public ProductoRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<(IReadOnlyList<Producto> items, long total)> GetPagedAsync(
        PagedQuery p, bool? bajoMinimo, string? search, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (bajoMinimo == true) where.Add("Stock <= Minimo");
        if (!string.IsNullOrWhiteSpace(search)) where.Add("(Codigo LIKE @search OR Descripcion LIKE @search)");
        var whereSql = "WHERE " + string.Join(" AND ", where);
        string? searchParam = string.IsNullOrWhiteSpace(search) ? null : $"%{search}%";

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Productos {whereSql}", new { search = searchParam });
        var items = await conn.QueryAsync<Producto>(
            $"""
             SELECT * FROM Productos {whereSql}
             ORDER BY Descripcion LIMIT @take OFFSET @skip
             """,
            new { search = searchParam, take = p.PageSize, skip = p.Offset });
        return (items.ToList(), total);
    }

    public async Task<Producto?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Producto>(
            "SELECT * FROM Productos WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Producto?> GetByCodigoAsync(string codigo, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Producto>(
            "SELECT * FROM Productos WHERE Codigo = @codigo AND IsDeleted = 0", new { codigo });
    }

    public async Task<Producto> InsertAsync(Producto p, string actor, CancellationToken ct = default)
    {
        p.ServerSeq = _clock.NextPro();
        p.FechaCreacion = p.FechaModificacion = DateTime.UtcNow.ToString("O");
        p.CreadoPor = p.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        p.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Productos
              (Uuid, Codigo, Descripcion, Stock, Minimo,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Codigo, @Descripcion, @Stock, @Minimo,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, p);
        return p;
    }

    public async Task<Producto> UpdateAsync(Producto p, string actor, CancellationToken ct = default)
    {
        p.ServerSeq = _clock.NextPro();
        p.FechaModificacion = DateTime.UtcNow.ToString("O");
        p.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Productos SET Codigo = @Codigo, Descripcion = @Descripcion,
              Stock = @Stock, Minimo = @Minimo,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, p);
        if (rows == 0) throw ApiException.NotFound("PRODUCTO_NOT_FOUND", "Producto no encontrado.");
        return p;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");
        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Productos SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("PRODUCTO_NOT_FOUND", "Producto no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Productos', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);
        tx.Commit();
    }
}