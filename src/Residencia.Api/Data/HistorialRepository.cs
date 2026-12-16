using Dapper;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class HistorialRepository : IHistorialRepository
{
    private readonly IDatabaseService _db;
    public HistorialRepository(IDatabaseService db) => _db = db;

    public async Task InsertAsync(Historial h, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        await conn.ExecuteAsync(
            """
            INSERT INTO Historial (FechaHora, Accion, Entidad, EntidadId, Detalle, UsuarioUuid)
            VALUES (@FechaHora, @Accion, @Entidad, @EntidadId, @Detalle, @UsuarioUuid);
            """,
            h);
    }

    public async Task<IReadOnlyList<Historial>> GetRecentAsync(int limit = 50,
        CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = await conn.QueryAsync<Historial>(
            "SELECT Id, FechaHora, Accion, Entidad, EntidadId, Detalle, UsuarioUuid " +
            "FROM Historial ORDER BY Id DESC LIMIT @limit;",
            new { limit });
        return rows.ToList();
    }
}