using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IRepuestoRepository
{
    Task<(IReadOnlyList<Repuesto> items, long total)> GetPagedAsync(
        PagedQuery p, bool? bajoMinimo, string? search, CancellationToken ct = default);
    Task<Repuesto?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Repuesto?> GetByCodigoAsync(string codigo, CancellationToken ct = default);
    Task<Repuesto> InsertAsync(Repuesto r, string actor, CancellationToken ct = default);
    Task<Repuesto> UpdateAsync(Repuesto r, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}