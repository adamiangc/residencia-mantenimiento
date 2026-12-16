using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IHistorialRepository
{
    Task InsertAsync(Historial h, CancellationToken ct = default);
    Task<IReadOnlyList<Historial>> GetRecentAsync(int limit = 50, CancellationToken ct = default);
}