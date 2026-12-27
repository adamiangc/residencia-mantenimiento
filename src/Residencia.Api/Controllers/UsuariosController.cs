using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Usuarios;
using Residencia.Api.Services;
using Residencia.Shared.Models;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/usuarios")]
[Authorize(Roles = "Administrador")]
public sealed class UsuariosController : ControllerBase
{
    private readonly IUsuarioRepository _repo;
    private readonly IValidator<CreateUsuarioRequest> _createV;
    private readonly IValidator<UpdateUsuarioRequest> _updateV;
    private readonly IAuditService _audit;

    public UsuariosController(IUsuarioRepository repo,
        IValidator<CreateUsuarioRequest> createV,
        IValidator<UpdateUsuarioRequest> updateV,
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
    public async Task<ActionResult<ApiResult<IReadOnlyList<UsuarioDto>>>> GetAll(CancellationToken ct)
    {
        var list = await _repo.GetAllAsync(ct);
        return Ok(ApiResult<IReadOnlyList<UsuarioDto>>.Success(
            list.Select(UsuarioDto.From).ToList()));
    }

    [HttpGet("{uuid}")]
    public async Task<ActionResult<ApiResult<UsuarioDto>>> GetByUuid(string uuid, CancellationToken ct)
    {
        var u = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");
        return Ok(ApiResult<UsuarioDto>.Success(UsuarioDto.From(u)));
    }

    [HttpPost]
    public async Task<ActionResult<ApiResult<UsuarioDto>>> Create(
        [FromBody] CreateUsuarioRequest req, CancellationToken ct)
    {
        var v = await _createV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ToApiException(v);

        if (await _repo.GetByUsernameAsync(req.Username, ct) is not null)
            throw ApiException.Conflict("USERNAME_EXISTS", "Ya existe un usuario con ese nombre.");

        var u = new Usuario
        {
            Uuid = Guid.NewGuid().ToString(),
            Username = req.Username,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(req.Password, workFactor: 12),
            Rol = req.Rol,
            Activo = req.Activo,
            DebeCambiarPassword = req.DebeCambiarPassword,
        };
        await _repo.InsertAsync(u, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "CREATE", "Usuario",
            entidadId: u.Uuid, detalle: u.Username, ct: ct);
        return CreatedAtAction(nameof(GetByUuid), new { uuid = u.Uuid },
            ApiResult<UsuarioDto>.Success(UsuarioDto.From(u)));
    }

    [HttpPut("{uuid}")]
    public async Task<ActionResult<ApiResult<UsuarioDto>>> Update(
        string uuid, [FromBody] UpdateUsuarioRequest req, CancellationToken ct)
    {
        var v = await _updateV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ToApiException(v);

        var u = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");

        // 4.1: protección del último administrador
        var degradaAdmin =
            u.Rol == "Administrador" && u.Activo &&
            (req.Rol != "Administrador" || !req.Activo);
        if (degradaAdmin)
        {
            var activosAdmin = await _repo.CountActiveAdminsAsync(ct);
            if (activosAdmin <= 1)
                throw ApiException.Conflict(
                    "LAST_ADMIN",
                    "No se puede desactivar ni degradar al último administrador activo.");
        }

        if (!string.IsNullOrEmpty(req.Password))
        {
            u.PasswordHash = BCrypt.Net.BCrypt.HashPassword(req.Password, workFactor: 12);
            u.DebeCambiarPassword = req.DebeCambiarPassword;
        }
        u.Rol = req.Rol;
        u.Activo = req.Activo;
        await _repo.UpdateAsync(u, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "UPDATE", "Usuario",
            entidadId: u.Uuid, detalle: u.Username, ct: ct);
        return Ok(ApiResult<UsuarioDto>.Success(UsuarioDto.From(u)));
    }

    [HttpDelete("{uuid}")]
    public async Task<IActionResult> Delete(string uuid, CancellationToken ct)
    {
        var u = await _repo.GetByUuidAsync(uuid, ct)
            ?? throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");

        if (u.Rol == "Administrador" && u.Activo)
        {
            var activosAdmin = await _repo.CountActiveAdminsAsync(ct);
            if (activosAdmin <= 1)
                throw ApiException.Conflict(
                    "LAST_ADMIN",
                    "No se puede eliminar al último administrador activo.");
        }

        await _repo.DeleteAsync(uuid, CurrentActor, ct);
        await _audit.RegistrarAsync(CurrentActor, "DELETE", "Usuario",
            entidadId: uuid, detalle: u.Username, ct: ct);
        return NoContent();
    }

    private static ApiException ToApiException(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}