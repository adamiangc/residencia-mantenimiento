using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class ContactoRepository : IContactoRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public ContactoRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<(IReadOnlyList<Contacto> items, long total)> GetPagedAsync(
        PagedQuery p, string? empresa, string? search, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (!string.IsNullOrWhiteSpace(empresa)) where.Add("Empresa = @empresa");
        if (!string.IsNullOrWhiteSpace(search)) where.Add("(Nombre LIKE @search OR Empresa LIKE @search)");
        var whereSql = "WHERE " + string.Join(" AND ", where);
        string? searchParam = string.IsNullOrWhiteSpace(search) ? null : $"%{search}%";

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Contactos {whereSql}", new { empresa, search = searchParam });
        var items = await conn.QueryAsync<Contacto>(
            $"""
             SELECT * FROM Contactos {whereSql}
             ORDER BY Nombre LIMIT @take OFFSET @skip
             """,
            new { empresa, search = searchParam, take = p.PageSize, skip = p.Offset });
        return (items.ToList(), total);
    }

    public async Task<Contacto?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Contacto>(
            "SELECT * FROM Contactos WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Contacto> InsertAsync(Contacto c, string actor, CancellationToken ct = default)
    {
        c.ServerSeq = _clock.NextPro();
        c.FechaCreacion = c.FechaModificacion = DateTime.UtcNow.ToString("O");
        c.CreadoPor = c.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        c.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Contactos
              (Uuid, Nombre, Empresa, Telefono, Email, Notas,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Nombre, @Empresa, @Telefono, @Email, @Notas,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, c);
        return c;
    }

    public async Task<Contacto> UpdateAsync(Contacto c, string actor, CancellationToken ct = default)
    {
        c.ServerSeq = _clock.NextPro();
        c.FechaModificacion = DateTime.UtcNow.ToString("O");
        c.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Contactos SET Nombre = @Nombre, Empresa = @Empresa,
              Telefono = @Telefono, Email = @Email, Notas = @Notas,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, c);
        if (rows == 0) throw ApiException.NotFound("CONTACTO_NOT_FOUND", "Contacto no encontrado.");
        return c;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");
        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Contactos SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("CONTACTO_NOT_FOUND", "Contacto no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Contactos', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);
        tx.Commit();
    }
}