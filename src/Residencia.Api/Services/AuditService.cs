using Residencia.Api.Data;
using Residencia.Shared.Models;

namespace Residencia.Api.Services;

public sealed class AuditService : IAuditService
{
    private readonly IHistorialRepository _repo;
    public AuditService(IHistorialRepository repo) => _repo = repo;

    public Task RegistrarAsync(string? actorUuid, string accion, string entidad,
        string? entidadId = null, string? detalle = null, CancellationToken ct = default)
    {
        var h = new Historial
        {
            FechaHora = DateTime.UtcNow.ToString("o"),
            Accion = accion,
            Entidad = entidad,
            EntidadId = entidadId,
            Detalle = detalle,
            UsuarioUuid = actorUuid,
        };
        return _repo.InsertAsync(h, ct);
    }
}