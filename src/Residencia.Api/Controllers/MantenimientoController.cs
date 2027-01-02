using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Maintenance;
using Residencia.Api.Services;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/mantenimiento")]
[Authorize(Roles = "Administrador")]
public sealed class MantenimientoController : ControllerBase
{
    private readonly IMaintenanceService _maint;
    private readonly IAuditService _audit;

    public MantenimientoController(IMaintenanceService maint, IAuditService audit)
    {
        _maint = maint;
        _audit = audit;
    }

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value ?? "unknown";

    /// <summary>
    /// Purga tombstones (Borrados) con FechaBorrado < now - días.
    /// Los archiva a JSON y los elimina de la BD. Default: 730 días (24 meses).
    /// </summary>
    [HttpPost("purga")]
    public async Task<ActionResult<ApiResult<PurgeResult>>> Purga(
        [FromQuery] int? dias, CancellationToken ct)
    {
        var daysOld = dias ?? 730;
        if (daysOld < 30)
            throw ApiException.BadRequest("PARAM_INVALID",
                "dias debe ser >= 30 para evitar purgas accidentales.");

        var result = await _maint.PurgeTombstonesAsync(daysOld, ct);

        await _audit.RegistrarAsync(CurrentActor, "PURGA", "Mantenimiento",
            detalle: $"dias={daysOld} pro={result.ProBorradosEliminados} " +
                     $"ppcl={result.PpclBorradosEliminados} " +
                     $"archive={result.ArchiveFile ?? "(ninguno)"}", ct: ct);

        return Ok(ApiResult<PurgeResult>.Success(result));
    }
}