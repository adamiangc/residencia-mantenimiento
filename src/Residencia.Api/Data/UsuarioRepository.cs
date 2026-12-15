using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public sealed class UsuarioRepository : IUsuarioRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public UsuarioRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    public async Task<IReadOnlyList<Usuario>> GetAllAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = await conn.QueryAsync<Usuario>(
            "SELECT * FROM Usuarios WHERE IsDeleted = 0 ORDER BY Username");
        return rows.ToList();
    }

    public async Task<Usuario?> GetByUuidAsync(string uuid, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Usuario>(
            "SELECT * FROM Usuarios WHERE Uuid = @uuid AND IsDeleted = 0", new { uuid });
    }

    public async Task<Usuario?> GetByUsernameAsync(string username, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.QuerySingleOrDefaultAsync<Usuario>(
            "SELECT * FROM Usuarios WHERE Username = @username AND IsDeleted = 0", new { username });
    }

    public async Task<Usuario> InsertAsync(Usuario user, string actorUuid, CancellationToken ct = default)
    {
        user.ServerSeq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");
        user.FechaCreacion = user.FechaModificacion = now;
        user.CreadoPor = user.ModificadoPor = actorUuid;

        using var conn = _db.CreateProConnection();
        user.Id = await conn.ExecuteScalarAsync<long>(
            """
            INSERT INTO Usuarios
              (Uuid, Username, PasswordHash, Rol, Activo, DebeCambiarPassword,
               FechaCreacion, FechaModificacion, CreadoPor, ModificadoPor,
               IsDeleted, DeletedAt, ServerSeq)
            VALUES
              (@Uuid, @Username, @PasswordHash, @Rol, @Activo, @DebeCambiarPassword,
               @FechaCreacion, @FechaModificacion, @CreadoPor, @ModificadoPor,
               0, NULL, @ServerSeq);
            SELECT last_insert_rowid();
            """, user);
        return user;
    }

    public async Task<Usuario> UpdateAsync(Usuario user, string actorUuid, CancellationToken ct = default)
    {
        user.ServerSeq = _clock.NextPro();
        user.FechaModificacion = DateTime.UtcNow.ToString("O");
        user.ModificadoPor = actorUuid;

        using var conn = _db.CreateProConnection();
        var rows = await conn.ExecuteAsync(
            """
            UPDATE Usuarios SET Username = @Username, PasswordHash = @PasswordHash,
              Rol = @Rol, Activo = @Activo, DebeCambiarPassword = @DebeCambiarPassword,
              FechaModificacion = @FechaModificacion, ModificadoPor = @ModificadoPor,
              ServerSeq = @ServerSeq
            WHERE Uuid = @Uuid AND IsDeleted = 0;
            """, user);
        if (rows == 0) throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");
        return user;
    }

    public async Task DeleteAsync(string uuid, string actorUuid, CancellationToken ct = default)
    {
        var seq = _clock.NextPro();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            """
            UPDATE Usuarios SET IsDeleted = 1, DeletedAt = @now,
              FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
            WHERE Uuid = @uuid AND IsDeleted = 0;
            """, new { uuid, now, actor = actorUuid, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, 'Usuarios', @uuid, @now, @seq);
            """, new { syncId = Guid.NewGuid().ToString("N"), uuid, now, seq }, tx);

        tx.Commit();
    }

    public async Task<long> CountActiveAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.ExecuteScalarAsync<long>(
            "SELECT COUNT(*) FROM Usuarios WHERE IsDeleted = 0");
    }

    public async Task<int> CountActiveAdminsAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        return await conn.ExecuteScalarAsync<int>(
            "SELECT COUNT(*) FROM Usuarios WHERE IsDeleted = 0 AND Activo = 1 AND Rol = 'Administrador';");
    }

    public async Task UpdateLoginAttemptsAsync(string uuid, int intentos,
        string? bloqueadoHasta, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        await conn.ExecuteAsync(
            "UPDATE Usuarios SET IntentosFallidos = @intentos, BloqueadoHasta = @bloqueadoHasta WHERE Uuid = @uuid;",
            new { uuid, intentos, bloqueadoHasta });
    }
}