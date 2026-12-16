namespace Residencia.Api.Services;

public interface IAuditService
{
    Task RegistrarAsync(
        string? actorUuid,
        string accion,
        string entidad,
        string? entidadId = null,
        string? detalle = null,
        CancellationToken ct = default);
}