using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Recordatorios;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/recordatorios")]
[Authorize]
public sealed class RecordatoriosController : ControllerBase
{
    private readonly IRecordatorioRepository _repo;
    private readonly IValidator<CreateRecordatorioRequest> _createV;
    private readonly IValidator<UpdateRecordatorioRequest> _updateV;
    private readonly IAuditService _audit;

    public RecordatoriosController(
        IRecordatorioRepository repo,
        IValidator<CreateRecordatorioRequest> createV,
        IValidator<UpdateRecordatorioRequest> updateV,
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
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<RecordatorioDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize, [FromQuery] bool? activo,
        CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, activo, ct);
        var dtos = items.Select(RecordatorioDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<RecordatorioDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<RecordatorioDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var r = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("REC_NOT_FOUND", "Recordatorio no encontrado.");
        return Ok(ApiResult<RecordatorioDto>.Success(RecordatorioDto.From(r)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<RecordatorioDto>>> Create(
        [FromBody] CreateRecordatorioRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var r = new Recordatorio
        {
            Uuid = Guid.NewGuid().ToString(),
            UbicacionUuid = req.UbicacionUuid, Fecha = req.Fecha, Tipo = req.Tipo,
            Periodicidad = req.Periodicidad, Descripcion = req.Descripcion, Activo = true,
        };
        await _repo.InsertAsync(r, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Recordatorio",
            entidadId: r.Uuid, detalle: r.Descripcion, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = r.Uuid },
            ApiResult<RecordatorioDto>.Success(RecordatorioDto.From(r)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<RecordatorioDto>>> Update(
        string uuid, [FromBody] UpdateRecordatorioRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var r = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("REC_NOT_FOUND", "Recordatorio no encontrado.");
        r.UbicacionUuid = req.UbicacionUuid; r.Fecha = req.Fecha; r.Tipo = req.Tipo;
        r.Periodicidad = req.Periodicidad; r.Descripcion = req.Descripcion;
        r.Activo = req.Activo; r.PausadoHasta = req.PausadoHasta;
        await _repo.UpdateAsync(r, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Recordatorio",
            entidadId: r.Uuid, detalle: r.Descripcion, ct: ct);
        return Ok(ApiResult<RecordatorioDto>.Success(RecordatorioDto.From(r)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Recordatorio",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}