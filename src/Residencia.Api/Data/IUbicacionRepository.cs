using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IUbicacionRepository
{
    Task<(IReadOnlyList<Ubicacion> items, long total)> GetPagedAsync(
        PagedQuery p, string? tipo, string? semaforo, CancellationToken ct = default);
    Task<Ubicacion?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Ubicacion> InsertAsync(Ubicacion u, string actor, CancellationToken ct = default);
    Task<Ubicacion> UpdateAsync(Ubicacion u, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}