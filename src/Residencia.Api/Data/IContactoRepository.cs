using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IContactoRepository
{
    Task<(IReadOnlyList<Contacto> items, long total)> GetPagedAsync(
        PagedQuery p, string? empresa, string? search, CancellationToken ct = default);
    Task<Contacto?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Contacto> InsertAsync(Contacto c, string actor, CancellationToken ct = default);
    Task<Contacto> UpdateAsync(Contacto c, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}