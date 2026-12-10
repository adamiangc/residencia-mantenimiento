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
}