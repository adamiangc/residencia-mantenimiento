using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IUsuarioRepository
{
    Task<IReadOnlyList<Usuario>> GetAllAsync(CancellationToken ct = default);
    Task<Usuario?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Usuario?> GetByUsernameAsync(string username, CancellationToken ct = default);
    Task<Usuario> InsertAsync(Usuario user, string actorUuid, CancellationToken ct = default);
    Task<Usuario> UpdateAsync(Usuario user, string actorUuid, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actorUuid, CancellationToken ct = default);
    Task<long> CountActiveAsync(CancellationToken ct = default);

    // --- 4.1 ---
    /// <summary>Cuenta cuántos usuarios con rol Administrador están activos y no borrados.</summary>
    Task<int> CountActiveAdminsAsync(CancellationToken ct = default);

    /// <summary>
    /// Actualiza solo los campos de bloqueo por intentos fallidos (no toca FechaModificacion
    /// ni la auditoría, para no ensuciar el sync en cada intento).
    /// </summary>
    Task UpdateLoginAttemptsAsync(string uuid, int intentos, string? bloqueadoHasta,
        CancellationToken ct = default);


}