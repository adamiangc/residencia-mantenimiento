using FluentValidation;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Residencia.Api.Contracts;
using Residencia.Api.DTOs.Auth;
using Residencia.Api.Services;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/auth")]
public sealed class AuthController : ControllerBase
{
    private readonly IAuthService _auth;
    private readonly IValidator<LoginRequest> _loginV;
    private readonly IValidator<ChangePasswordRequest> _changeV;
    private readonly IAuditService _audit;

    public AuthController(IAuthService auth,
        IValidator<LoginRequest> loginV,
        IValidator<ChangePasswordRequest> changeV,
        IAuditService audit)
    {
        _auth = auth;
        _loginV = loginV;
        _changeV = changeV;
        _audit = audit;
    }

    [HttpPost("login")]
    [AllowAnonymous]
    [EnableRateLimiting("login")]
    public async Task<ActionResult<ApiResult<LoginResponse>>> Login(
        [FromBody] LoginRequest req, CancellationToken ct)
    {
        var v = await _loginV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ToApiException(v);
        var resp = await _auth.LoginAsync(req, ct);
        await _audit.RegistrarAsync(resp.User.Uuid, "LOGIN", "Auth",
            entidadId: resp.User.Uuid, ct: ct);
        return Ok(ApiResult<LoginResponse>.Success(resp));
    }

    [HttpPost("logout")]
    [Authorize]
    public async Task<IActionResult> Logout(CancellationToken ct)
    {
        var uuid = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value;
        await _audit.RegistrarAsync(uuid, "LOGOUT", "Auth", entidadId: uuid, ct: ct);
        return Ok(new { ok = true });
    }

    [HttpPost("change-password")]
    [Authorize]
    public async Task<IActionResult> ChangePassword(
        [FromBody] ChangePasswordRequest req, CancellationToken ct)
    {
        var v = await _changeV.ValidateAsync(req, ct);
        if (!v.IsValid) throw ToApiException(v);
        var uuid = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;
        await _auth.ChangePasswordAsync(uuid, req, ct);
        await _audit.RegistrarAsync(uuid, "CHANGE_PASSWORD", "Auth",
            entidadId: uuid, ct: ct);
        return Ok(new { ok = true });
    }

    private static ApiException ToApiException(FluentValidation.Results.ValidationResult v)
        => ApiException.BadRequest("VALIDATION_FAILED", "Datos inválidos.",
            v.Errors.GroupBy(e => e.PropertyName)
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray()));
}