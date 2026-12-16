using Residencia.Api.Services;

namespace Residencia.Api.Tests.Fakes;

public sealed class FakeAuditService : IAuditService
{
    public record Entry(string? ActorUuid, string Accion, string Entidad,
        string? EntidadId, string? Detalle);

    public List<Entry> Entries { get; } = new();

    public Task RegistrarAsync(string? actorUuid, string accion, string entidad,
        string? entidadId = null, string? detalle = null, CancellationToken ct = default)
    {
        Entries.Add(new Entry(actorUuid, accion, entidad, entidadId, detalle));
        return Task.CompletedTask;
    }
}