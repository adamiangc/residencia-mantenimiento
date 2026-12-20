using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class MantenimientoRepository : IMantenimientoRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;

    public MantenimientoRepository(IDatabaseService db, ISyncClock clock)
    {
        _db = db;
        _clock = clock;
    }

    public async Task<(IReadOnlyList<Mantenimiento> items, long total)> GetPagedAsync(
        PagedQuery p, string? estado, string? fechaInicio, string? fechaFin,
        string? tecnico, CancellationToken ct = default)
    {
        var where = new List<string> { "IsDeleted = 0" };
        if (!string.IsNullOrEmpty(estado)) where.Add("Estado = @estado");
        if (!string.IsNullOrEmpty(fechaInicio)) where.Add("FechaProgramada >= @fechaInicio");
        if (!string.IsNullOrEmpty(fechaFin)) where.Add("FechaProgramada <= @fechaFin");
        if (!string.IsNullOrEmpty(tecnico))
            where.Add("(Tecnico IS NOT NULL AND LOWER(Tecnico) LIKE '%' || LOWER(@tecnico) || '%')");
        var whereSql = "WHERE " + string.Join(" AND ", where);

        using var conn = _db.CreateProConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM Mantenimientos {whereSql}",
            new { estado, fechaInicio, fechaFin, tecnico });

        var items = await conn.QueryAsync<Mantenimiento>(
            $"""
             SELECT * FROM Mantenimientos {whereSql}
             ORDER BY FechaProgramada DESC, FechaCreacion DESC
             LIMIT @take OFFSET @skip
             """,
            new
            {
                estado,
                fechaInicio,
                fechaFin,
                tecnico,
                take = p.PageSize,
                skip = p.Offset
            });

        return (items.ToList(), total);
    }

    public async Task<Mantenimiento?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Mantenimiento>(
            "SELECT * FROM Mantenimientos WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Mantenimiento> InsertAsync(Mantenimiento m, string actor, CancellationToken ct = default)
    {
        m.ServerSeq = _clock.NextPro();
        m.FechaCreacion = m.FechaModificacion = DateTime.UtcNow.ToString("O");
        m.CreadoPor = m.ModificadoPor = actor;
        if (string.IsNullOrEmpty(m.Estado)) m.Estado = "Pendiente";

        using var conn = _db.CreateProConnection();
        m.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Mantenimientos
              (Uuid, UbicacionUuid, Descripcion, Fecha, FechaProgramada, Tecnico,
               Urgente, Estado, Tipo, Categoria, RecordatorioUuid,
               FinalizadoDesde, MotivoRechazo, PausadoHasta,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @UbicacionUuid, @Descripcion, @Fecha, @FechaProgramada, @Tecnico,
               @Urgente, @Estado, @Tipo, @Categoria, @RecordatorioUuid,
               @FinalizadoDesde, @MotivoRechazo, @PausadoHasta,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, m);
        return m;
    }

    public async Task<Mantenimiento> UpdateAsync(Mantenimiento m, string actor, CancellationToken ct = default)
    {
        m.ServerSeq = _clock.NextPro();
        m.FechaModificacion = DateTime.UtcNow.ToString("O");
        m.ModificadoPor = actor;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Mantenimientos SET
              UbicacionUuid = @UbicacionUuid, Descripcion = @Descripcion,
              Fecha = @Fecha, FechaProgramada = @FechaProgramada, Tecnico = @Tecnico,
              Urgente = @Urgente, Estado = @Estado, Tipo = @Tipo, Categoria = @Categoria,
              RecordatorioUuid = @RecordatorioUuid, PausadoHasta = @PausadoHasta,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, m);
        if (rows == 0) throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado.");
        return m;
    }

    public async Task<Mantenimiento> FinalizarAsync(
        string uuid, string finalizadoDesde, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Mantenimientos SET
              Estado = 'Finalizado', Fecha = @now, FinalizadoDesde = @finalizadoDesde,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0 AND Estado <> 'Finalizado';
            """, new { uuid, now, finalizadoDesde, actor, seq });
        if (rows == 0) throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado o ya finalizado.");

        return (await GetByUuidAsync(uuid, ct))!;
    }

    public async Task<Mantenimiento> RechazarAsync(
        string uuid, string motivo, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Mantenimientos SET
              Estado = 'Rechazado', MotivoRechazo = @motivo,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0 AND Estado <> 'Rechazado';
            """, new { uuid, motivo, now, actor, seq });
        if (rows == 0) throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado o ya rechazado.");

        return (await GetByUuidAsync(uuid, ct))!;
    }

    public async Task DeleteAsync(string uuid, string actor, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Mantenimientos SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Mantenimientos', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);

        tx.Commit();
    }
}