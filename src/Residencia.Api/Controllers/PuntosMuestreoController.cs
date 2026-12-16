using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.PuntosMuestreo;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/puntos-muestreo")]
[Authorize]
public sealed class PuntosMuestreoController : ControllerBase
{
    private readonly IPuntoMuestreoRepository _repo;
    private readonly IValidator<CreatePuntoMuestreoRequest> _createV;
    private readonly IValidator<UpdatePuntoMuestreoRequest> _updateV;
    private readonly IAuditService _audit;

    public PuntosMuestreoController(IPuntoMuestreoRepository repo,
        IValidator<CreatePuntoMuestreoRequest> createV,
        IValidator<UpdatePuntoMuestreoRequest> updateV,
        IAuditService audit)
    {
        _repo = repo;
        _createV = createV;
        _updateV = updateV;
        _audit = audit;
    }

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpGet]
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<PuntoMuestreoDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] string? search, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, search, ct);
        var dtos = items.Select(PuntoMuestreoDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<PuntoMuestreoDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<PuntoMuestreoDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var pm = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("PUNTO_NOT_FOUND", "Punto de muestreo no encontrado.");
        return Ok(ApiResult<PuntoMuestreoDto>.Success(PuntoMuestreoDto.From(pm)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<PuntoMuestreoDto>>> Create(
        [FromBody] CreatePuntoMuestreoRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var pm = new PuntoMuestreo { Uuid = Guid.NewGuid().ToString(), Nombre = req.Nombre };
        await _repo.InsertAsync(pm, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "PuntoMuestreo",
            entidadId: pm.Uuid, detalle: pm.Nombre, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = pm.Uuid },
            ApiResult<PuntoMuestreoDto>.Success(PuntoMuestreoDto.From(pm)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<PuntoMuestreoDto>>> Update(
        string uuid, [FromBody] UpdatePuntoMuestreoRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var pm = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("PUNTO_NOT_FOUND", "Punto de muestreo no encontrado.");
        pm.Nombre = req.Nombre;
        await _repo.UpdateAsync(pm, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "PuntoMuestreo",
            entidadId: pm.Uuid, detalle: pm.Nombre, ct: ct);
        return Ok(ApiResult<PuntoMuestreoDto>.Success(PuntoMuestreoDto.From(pm)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "PuntoMuestreo",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}