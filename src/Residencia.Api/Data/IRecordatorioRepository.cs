using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IRecordatorioRepository
{
    Task<(IReadOnlyList<Recordatorio> items, long total)> GetPagedAsync(
        PagedQuery p, bool? activo, CancellationToken ct = default);
    Task<Recordatorio?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Recordatorio> InsertAsync(Recordatorio r, string actor, CancellationToken ct = default);
    Task<Recordatorio> UpdateAsync(Recordatorio r, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}