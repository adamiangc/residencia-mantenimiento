using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IProductoRepository
{
    Task<(IReadOnlyList<Producto> items, long total)> GetPagedAsync(
        PagedQuery p, bool? bajoMinimo, string? search, CancellationToken ct = default);
    Task<Producto?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Producto?> GetByCodigoAsync(string codigo, CancellationToken ct = default);
    Task<Producto> InsertAsync(Producto p, string actor, CancellationToken ct = default);
    Task<Producto> UpdateAsync(Producto p, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}