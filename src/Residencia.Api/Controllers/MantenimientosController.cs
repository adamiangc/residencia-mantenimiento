using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Mantenimientos;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/mantenimientos")]
[Authorize]
public sealed class MantenimientosController : ControllerBase
{
    private readonly IMantenimientoRepository _repo;
    private readonly IValidator<CreateMantenimientoRequest> _createV;
    private readonly IValidator<UpdateMantenimientoRequest> _updateV;
    private readonly IValidator<RechazarMantenimientoRequest> _rechazarV;
    private readonly IAuditService _audit;

    public MantenimientosController(
        IMantenimientoRepository repo,
        IValidator<CreateMantenimientoRequest> createV,
        IValidator<UpdateMantenimientoRequest> updateV,
        IValidator<RechazarMantenimientoRequest> rechazarV,
        IAuditService audit)
    {
        _repo = repo;
        _createV = createV;
        _updateV = updateV;
        _rechazarV = rechazarV;
        _audit = audit;
    }

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpGet]
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<MantenimientoDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] string? estado, [FromQuery] string? fechaInicio,
        [FromQuery] string? fechaFin, [FromQuery] string? tecnico,
        CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(
            p, estado, fechaInicio, fechaFin, tecnico, ct);
        var dtos = items.Select(MantenimientoDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<MantenimientoDto>>.Success(
            dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<MantenimientoDto>>> GetByUuid(
        string uuid, CancellationToken ct)
    {
        var m = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado.");
        return Ok(ApiResult<MantenimientoDto>.Success(MantenimientoDto.From(m)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<MantenimientoDto>>> Create(
        [FromBody] CreateMantenimientoRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var m = new Mantenimiento
        {
            Uuid = Guid.NewGuid().ToString(),
            UbicacionUuid = req.UbicacionUuid,
            Descripcion = req.Descripcion,
            Fecha = req.Fecha,
            FechaProgramada = req.FechaProgramada,
            Tecnico = req.Tecnico,
            Urgente = req.Urgente,
            Tipo = req.Tipo,
            Categoria = req.Categoria,
            RecordatorioUuid = req.RecordatorioUuid,
            Estado = "Pendiente",
        };
        await _repo.InsertAsync(m, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Mantenimiento",
            entidadId: m.Uuid, detalle: m.Descripcion, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = m.Uuid },
            ApiResult<MantenimientoDto>.Success(MantenimientoDto.From(m)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<MantenimientoDto>>> Update(
        string uuid, [FromBody] UpdateMantenimientoRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var m = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("MANT_NOT_FOUND", "Mantenimiento no encontrado.");
        m.UbicacionUuid = req.UbicacionUuid;
        m.Descripcion = req.Descripcion;
        m.Fecha = req.Fecha;
        m.FechaProgramada = req.FechaProgramada;
        m.Tecnico = req.Tecnico;
        m.Urgente = req.Urgente;
        m.Estado = req.Estado;
        m.Tipo = req.Tipo;
        m.Categoria = req.Categoria;
        m.RecordatorioUuid = req.RecordatorioUuid;
        m.PausadoHasta = req.PausadoHasta;
        await _repo.UpdateAsync(m, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Mantenimiento",
            entidadId: m.Uuid, detalle: m.Descripcion, ct: ct);
        return Ok(ApiResult<MantenimientoDto>.Success(MantenimientoDto.From(m)));
    }

    [HttpPost("{uuid}/finalizar")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<MantenimientoDto>>> Finalizar(
        string uuid, [FromBody] FinalizarMantenimientoRequest? req, CancellationToken ct)
    {
        var desde = req?.FinalizadoDesde ?? "PC";
        if (desde is not ("PC" or "Movil"))
            throw ApiException.BadRequest("INVALID_ORIGEN",
                "FinalizadoDesde debe ser 'PC' o 'Movil'.");

        var m = await _repo.FinalizarAsync(uuid, desde, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "FINALIZAR", "Mantenimiento",
            entidadId: m.Uuid, detalle: desde, ct: ct);
        return Ok(ApiResult<MantenimientoDto>.Success(MantenimientoDto.From(m)));
    }

    [HttpPost("{uuid}/rechazar")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<MantenimientoDto>>> Rechazar(
        string uuid, [FromBody] RechazarMantenimientoRequest req, CancellationToken ct)
    {
        var v = await _rechazarV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var m = await _repo.RechazarAsync(uuid, req.MotivoRechazo, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "RECHAZAR", "Mantenimiento",
            entidadId: m.Uuid, detalle: req.MotivoRechazo, ct: ct);
        return Ok(ApiResult<MantenimientoDto>.Success(MantenimientoDto.From(m)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Mantenimiento",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}