using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Backups;
using Residencia.Api.Contracts;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/backups")]
[Authorize(Roles = "Administrador")]
public sealed class BackupsController : ControllerBase
{
    private readonly IBackupService _backups;
    public BackupsController(IBackupService backups) => _backups = backups;

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpPost("crear")]
    public async Task<ActionResult<ApiResult<object>>> Crear(CancellationToken ct)
    {
        var nombre = await _backups.CreateAsync(CurrentActor, ct);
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