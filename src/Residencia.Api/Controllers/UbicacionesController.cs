using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Ubicaciones;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/ubicaciones")]
[Authorize]
public sealed class UbicacionesController : ControllerBase
{
    private readonly IUbicacionRepository _repo;
    private readonly IValidator<CreateUbicacionRequest> _createV;
    private readonly IValidator<UpdateUbicacionRequest> _updateV;
    private readonly IAuditService _audit;

    public UbicacionesController(
        IUbicacionRepository repo,
        IValidator<CreateUbicacionRequest> createV,
        IValidator<UpdateUbicacionRequest> updateV,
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
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<UbicacionDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] string? tipo, [FromQuery] string? semaforo, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, tipo, semaforo, ct);
        var dtos = items.Select(UbicacionDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<UbicacionDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<UbicacionDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var u = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("UBICACION_NOT_FOUND", "Ubicación no encontrada.");
        return Ok(ApiResult<UbicacionDto>.Success(UbicacionDto.From(u)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<UbicacionDto>>> Create(
        [FromBody] CreateUbicacionRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var u = new Ubicacion
        {
            Uuid = Guid.NewGuid().ToString(),
            Nombre = req.Nombre, Planta = req.Planta, Tipo = req.Tipo, Semaforo = req.Semaforo,
        };
        await _repo.InsertAsync(u, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Ubicacion",
            entidadId: u.Uuid, detalle: u.Nombre, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = u.Uuid },
            ApiResult<UbicacionDto>.Success(UbicacionDto.From(u)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<UbicacionDto>>> Update(
        string uuid, [FromBody] UpdateUbicacionRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var u = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("UBICACION_NOT_FOUND", "Ubicación no encontrada.");
        u.Nombre = req.Nombre; u.Planta = req.Planta; u.Tipo = req.Tipo; u.Semaforo = req.Semaforo;
        await _repo.UpdateAsync(u, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Ubicacion",
            entidadId: u.Uuid, detalle: u.Nombre, ct: ct);
        return Ok(ApiResult<UbicacionDto>.Success(UbicacionDto.From(u)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Ubicacion",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}