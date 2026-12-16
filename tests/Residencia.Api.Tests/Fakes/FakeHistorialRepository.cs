using Residencia.Api.Data;
using Residencia.Shared.Models;

namespace Residencia.Api.Tests.Fakes;

public sealed class FakeHistorialRepository : IHistorialRepository
{
    public List<Historial> Items { get; } = new();

    public Task InsertAsync(Historial h, CancellationToken ct = default)
    {
        h.Id = Items.Count + 1;
        Items.Add(h);
        return Task.CompletedTask;
    }

    public Task<IReadOnlyList<Historial>> GetRecentAsync(int limit = 50,
        CancellationToken ct = default)
        => Task.FromResult<IReadOnlyList<Historial>>(
            Items.AsEnumerable().Reverse().Take(limit).ToList());
}