using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Repuestos;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/repuestos")]
[Authorize]
public sealed class RepuestosController : ControllerBase
{
    private readonly IRepuestoRepository _repo;
    private readonly IValidator<CreateRepuestoRequest> _createV;
    private readonly IValidator<UpdateRepuestoRequest> _updateV;
    private readonly IAuditService _audit;

    public RepuestosController(IRepuestoRepository repo,
        IValidator<CreateRepuestoRequest> createV,
        IValidator<UpdateRepuestoRequest> updateV,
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
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<RepuestoDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] bool? bajoMinimo, [FromQuery] string? search, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, bajoMinimo, search, ct);
        var dtos = items.Select(RepuestoDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<RepuestoDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<RepuestoDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var r = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("REPUESTO_NOT_FOUND", "Repuesto no encontrado.");
        return Ok(ApiResult<RepuestoDto>.Success(RepuestoDto.From(r)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<RepuestoDto>>> Create(
        [FromBody] CreateRepuestoRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        if (await _repo.GetByCodigoAsync(req.Codigo, ct) is not null)
            throw ApiException.Conflict("CODIGO_EXISTS", "Ya existe un repuesto con ese código.");

        var r = new Repuesto
        {
            Uuid = Guid.NewGuid().ToString(),
            Codigo = req.Codigo, Nombre = req.Nombre, Stock = req.Stock, Minimo = req.Minimo,
        };
        await _repo.InsertAsync(r, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Repuesto",
            entidadId: r.Uuid, detalle: $"{r.Codigo} · {r.Nombre}", ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = r.Uuid },
            ApiResult<RepuestoDto>.Success(RepuestoDto.From(r)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<RepuestoDto>>> Update(
        string uuid, [FromBody] UpdateRepuestoRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var r = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("REPUESTO_NOT_FOUND", "Repuesto no encontrado.");

        var porCodigo = await _repo.GetByCodigoAsync(req.Codigo, ct);
        if (porCodigo is not null && porCodigo.Uuid != uuid)
            throw ApiException.Conflict("CODIGO_EXISTS", "Ya existe otro repuesto con ese código.");

        r.Codigo = req.Codigo; r.Nombre = req.Nombre;
        r.Stock = req.Stock; r.Minimo = req.Minimo;
        await _repo.UpdateAsync(r, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Repuesto",
            entidadId: r.Uuid, detalle: $"{r.Codigo} · {r.Nombre}", ct: ct);
        return Ok(ApiResult<RepuestoDto>.Success(RepuestoDto.From(r)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Repuesto",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}