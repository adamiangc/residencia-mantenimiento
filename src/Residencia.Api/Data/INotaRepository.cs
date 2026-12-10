using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface INotaRepository
{
    Task<(IReadOnlyList<Nota> items, long total)> GetPagedAsync(
        PagedQuery p, bool? completada, string? prioridad, string? ubicacionUuid,
        CancellationToken ct = default);
    Task<Nota?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Nota> InsertAsync(Nota n, string actor, CancellationToken ct = default);
    Task<Nota> UpdateAsync(Nota n, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}