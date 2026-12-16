using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Notas;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/notas")]
[Authorize]
public sealed class NotasController : ControllerBase
{
    private readonly INotaRepository _repo;
    private readonly IValidator<CreateNotaRequest> _createV;
    private readonly IValidator<UpdateNotaRequest> _updateV;
    private readonly IAuditService _audit;

    public NotasController(INotaRepository repo,
        IValidator<CreateNotaRequest> createV,
        IValidator<UpdateNotaRequest> updateV,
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
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<NotaDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] bool? completada, [FromQuery] string? prioridad,
        [FromQuery] string? ubicacionUuid, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, completada, prioridad, ubicacionUuid, ct);
        var dtos = items.Select(NotaDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<NotaDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<NotaDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var n = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("NOTA_NOT_FOUND", "Nota no encontrada.");
        return Ok(ApiResult<NotaDto>.Success(NotaDto.From(n)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<NotaDto>>> Create(
        [FromBody] CreateNotaRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var n = new Nota
        {
            Uuid = Guid.NewGuid().ToString(),
            Titulo = req.Titulo, Descripcion = req.Descripcion,
            Fecha = req.Fecha, Hora = req.Hora, Prioridad = req.Prioridad,
            UbicacionUuid = req.UbicacionUuid, Completada = false,
        };
        await _repo.InsertAsync(n, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Nota",
            entidadId: n.Uuid, detalle: n.Titulo, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = n.Uuid },
            ApiResult<NotaDto>.Success(NotaDto.From(n)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<NotaDto>>> Update(
        string uuid, [FromBody] UpdateNotaRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var n = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("NOTA_NOT_FOUND", "Nota no encontrada.");
        n.Titulo = req.Titulo; n.Descripcion = req.Descripcion;
        n.Fecha = req.Fecha; n.Hora = req.Hora; n.Prioridad = req.Prioridad;
        n.UbicacionUuid = req.UbicacionUuid; n.Completada = req.Completada;
        n.PausadoHasta = req.PausadoHasta;
        await _repo.UpdateAsync(n, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Nota",
            entidadId: n.Uuid, detalle: n.Titulo, ct: ct);
        return Ok(ApiResult<NotaDto>.Success(NotaDto.From(n)));
    }

    [HttpPost("{uuid}/completar")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<NotaDto>>> Completar(
        string uuid, [FromBody] CompletarNotaRequest req, CancellationToken ct)
    {
        var n = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("NOTA_NOT_FOUND", "Nota no encontrada.");
        n.Completada = req.Completada;
        await _repo.UpdateAsync(n, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor,
            req.Completada ? "COMPLETAR" : "REABRIR", "Nota",
            entidadId: n.Uuid, detalle: n.Titulo, ct: ct);
        return Ok(ApiResult<NotaDto>.Success(NotaDto.From(n)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Nota",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}