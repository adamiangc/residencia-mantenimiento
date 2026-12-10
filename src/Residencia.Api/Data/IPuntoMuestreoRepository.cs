using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IPuntoMuestreoRepository
{
    Task<(IReadOnlyList<PuntoMuestreo> items, long total)> GetPagedAsync(
        PagedQuery p, string? search, CancellationToken ct = default);
    Task<PuntoMuestreo?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<PuntoMuestreo> InsertAsync(PuntoMuestreo pm, string actor, CancellationToken ct = default);
    Task<PuntoMuestreo> UpdateAsync(PuntoMuestreo pm, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}