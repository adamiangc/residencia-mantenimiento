using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Ppcl;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/ppcl")]
[Authorize]
public sealed class PpclController : ControllerBase
{
    private static readonly Dictionary<string, string> SlugToEntidad =
        new(StringComparer.OrdinalIgnoreCase)
        {
            ["puntos-terminales"]  = "PpclPuntosTerminales",
            ["apertura-semanal"]   = "PpclAperturaSemanal",
            ["purga-acumulador"]   = "PpclPurgaAcumulador",
            ["turbidez"]           = "PpclTurbidez",
            ["cloro-ph"]           = "PpclCloroPh",
            ["purga-mensual"]      = "PpclPurgaMensual",
            ["depositos-afch"]     = "PpclDepositosAfch",
            ["acumulador-retorno"] = "PpclAcumuladorRetorno",
            ["incendios"]          = "PpclIncendios",
        };

    private readonly IPpclRepository _repo;
    public PpclController(IPpclRepository repo) => _repo = repo;

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    private static string ResolveEntidad(string slug)
        => SlugToEntidad.TryGetValue(slug, out var e)
            ? e
            : throw ApiException.NotFound("PPCL_TABLA_NOT_FOUND",
                $"La tabla PPCL '{slug}' no existe. Válidas: " +
                string.Join(", ", SlugToEntidad.Keys));

    [HttpGet("mes/{mes}")]
    public async Task<ActionResult<ApiResult<PpclMesAgregado>>> GetMes(
        string mes, CancellationToken ct)
    {
        var r = await _repo.GetMesAsync(mes, ct);
        return Ok(ApiResult<PpclMesAgregado>.Success(r));
    }

    [HttpGet("{tabla}")]
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<PpclRecordDto>>>> GetAll(
        string tabla, [FromQuery] string? mes, [FromQuery] int? page,
        [FromQuery] int? pageSize, CancellationToken ct)
    {
        var entidad = ResolveEntidad(tabla);
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(entidad, mes, p, ct);
        return Ok(ApiPagedResult<IReadOnlyList<PpclRecordDto>>.Success(
            items, p.Page, p.PageSize, total));
    }

    [HttpGet("{tabla}/{uuid}")]
    public async Task<ActionResult<ApiResult<PpclRecordDto>>> GetByUuid(
        string tabla, string uuid, CancellationToken ct)
    {
        var entidad = ResolveEntidad(tabla);
        var r = await _repo.GetByUuidAsync(entidad, uuid, ct)
            ?? throw ApiException.NotFound("PPCL_NOT_FOUND", "Registro PPCL no encontrado.");
        return Ok(ApiResult<PpclRecordDto>.Success(r));
    }

    [HttpPost("{tabla}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<PpclRecordDto>>> Create(
        string tabla, [FromBody] JsonElement payload, CancellationToken ct)
    {
        var entidad = ResolveEntidad(tabla);
        var req = new PpclRecordRequest(payload);
        var r = await _repo.InsertAsync(entidad, req, CurrentActor, ct);
        return CreatedAtAction(nameof(GetByUuid),
            new { tabla, uuid = r.Uuid },
            ApiResult<PpclRecordDto>.Success(r));
    }

    [HttpPut("{tabla}/{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<PpclRecordDto>>> Update(
        string tabla, string uuid, [FromBody] JsonElement payload, CancellationToken ct)
    {
        var entidad = ResolveEntidad(tabla);
        var req = new PpclRecordRequest(payload);
        var r = await _repo.UpdateAsync(entidad, uuid, req, CurrentActor, ct);
        return Ok(ApiResult<PpclRecordDto>.Success(r));
    }

    [HttpDelete("{tabla}/{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string tabla, string uuid, CancellationToken ct)
    {
        var entidad = ResolveEntidad(tabla);
        await _repo.DeleteAsync(entidad, uuid, CurrentActor, ct);
        return NoContent();
    }
}