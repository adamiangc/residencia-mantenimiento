using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Contactos;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/contactos")]
[Authorize]
public sealed class ContactosController : ControllerBase
{
    private readonly IContactoRepository _repo;
    private readonly IValidator<CreateContactoRequest> _createV;
    private readonly IValidator<UpdateContactoRequest> _updateV;
    private readonly IAuditService _audit;

    public ContactosController(IContactoRepository repo,
        IValidator<CreateContactoRequest> createV,
        IValidator<UpdateContactoRequest> updateV,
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
    public async Task<ActionResult<ApiPagedResult<IReadOnlyList<ContactoDto>>>> GetAll(
        [FromQuery] int? page, [FromQuery] int? pageSize,
        [FromQuery] string? empresa, [FromQuery] string? search, CancellationToken ct)
    {
        var p = PagedQuery.From(page, pageSize);
        var (items, total) = await _repo.GetPagedAsync(p, empresa, search, ct);
        var dtos = items.Select(ContactoDto.From).ToList();
        return Ok(ApiPagedResult<IReadOnlyList<ContactoDto>>.Success(dtos, p.Page, p.PageSize, total));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<ContactoDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var c = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("CONTACTO_NOT_FOUND", "Contacto no encontrado.");
        return Ok(ApiResult<ContactoDto>.Success(ContactoDto.From(c)));
    }

    [HttpPost]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<ContactoDto>>> Create(
        [FromBody] CreateContactoRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var c = new Contacto
        {
            Uuid = Guid.NewGuid().ToString(),
            Nombre = req.Nombre, Empresa = req.Empresa,
            Telefono = req.Telefono, Email = req.Email, Notas = req.Notas,
        };
        await _repo.InsertAsync(c, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Contacto",
            entidadId: c.Uuid, detalle: c.Nombre, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = c.Uuid },
            ApiResult<ContactoDto>.Success(ContactoDto.From(c)));
    }

    [HttpPut("{uuid}")]
    [Authorize(Roles = "Administrador,Tecnico")]
    public async Task<ActionResult<ApiResult<ContactoDto>>> Update(
        string uuid, [FromBody] UpdateContactoRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ValidationError(v);

        var c = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("CONTACTO_NOT_FOUND", "Contacto no encontrado.");
        c.Nombre = req.Nombre; c.Empresa = req.Empresa;
        c.Telefono = req.Telefono; c.Email = req.Email; c.Notas = req.Notas;
        await _repo.UpdateAsync(c, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Contacto",
            entidadId: c.Uuid, detalle: c.Nombre, ct: ct);
        return Ok(ApiResult<ContactoDto>.Success(ContactoDto.From(c)));
    }

    [HttpDelete("{uuid}")]
    [Authorize(Roles = "Administrador")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Contacto",
            entidadId: uuid, ct: ct);
        return NoContent();
    }

    private static ApiException ValidationError(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}