using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Backups;
using Residencia.Api.Contracts;
using Residencia.Api.Services;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/backups")]
[Authorize(Roles = "Administrador")]
public sealed class BackupsController : ControllerBase
{
    private readonly IBackupService _backups;
    private readonly IAuditService _audit;

    public BackupsController(IBackupService backups, IAuditService audit)
    {
        _backups = backups;
        _audit = audit;
    }

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpPost("crear")]
    public async Task<ActionResult<ApiResult<object>>> Crear(CancellationToken ct)
    {
        var nombre = await _backups.CreateAsync(CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE_BACKUP", "Backup",
            entidadId: nombre, detalle: nombre, ct: ct);
        return Ok(ApiResult<object>.Success(new { nombre }));
    }

    [HttpGet("listar")]
    public ActionResult<ApiResult<IReadOnlyList<BackupInfo>>> Listar()
    {
        var lista = _backups.List();
        return Ok(ApiResult<IReadOnlyList<BackupInfo>>.Success(lista));
    }

    [HttpPost("restaurar/{nombre}")]
    public async Task<IActionResult> Restaurar(string nombre, CancellationToken ct)
    {
        await _backups.RestoreAsync(nombre, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "RESTORE_BACKUP", "Backup",
            entidadId: nombre, detalle: nombre, ct: ct);
        return Ok(new { ok = true, restaurado = nombre });
    }

    [HttpGet("descargar/{nombre}")]
    public IActionResult Descargar(string nombre)
    {
        var ruta = _backups.GetPath(nombre);
        if (!System.IO.File.Exists(ruta))
            throw ApiException.NotFound("BACKUP_NOT_FOUND", "El backup no existe.");
        return PhysicalFile(ruta, "application/zip", nombre);
    }
}