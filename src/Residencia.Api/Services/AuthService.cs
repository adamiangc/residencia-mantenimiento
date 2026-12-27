using Residencia.Api.Auth;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Auth;
using Residencia.Api.DTOs.Usuarios;

namespace Residencia.Api.Services;

public sealed class AuthService : IAuthService
{
    private const int MaxIntentosFallidos = 5;
    private static readonly TimeSpan DuracionBloqueo = TimeSpan.FromMinutes(15);

    private readonly IUsuarioRepository _usuarios;
    private readonly IJwtTokenService _jwt;

    public AuthService(IUsuarioRepository usuarios, IJwtTokenService jwt)
    {
        _usuarios = usuarios;
        _jwt = jwt;
    }

    public async Task<LoginResponse> LoginAsync(LoginRequest req, CancellationToken ct = default)
    {
        var user = await _usuarios.GetByUsernameAsync(req.Username, ct);
        if (user is null || !user.Activo)
            throw ApiException.Unauthorized("INVALID_CREDENTIALS", "Usuario o contraseña incorrectos.");

        // 4.1: bloqueo vigente
        if (!string.IsNullOrEmpty(user.BloqueadoHasta)
            && DateTime.TryParse(user.BloqueadoHasta, null,
                System.Globalization.DateTimeStyles.RoundtripKind, out var hasta)
            && hasta > DateTime.UtcNow)
        {
            throw ApiException.Unauthorized(
                "USER_LOCKED",
                $"Cuenta bloqueada hasta {hasta.ToLocalTime():HH:mm}. Inténtalo de nuevo más tarde.");
        }

        if (!BCrypt.Net.BCrypt.Verify(req.Password, user.PasswordHash))
        {
            user.IntentosFallidos += 1;
            string? bloqueadoHasta = null;
            if (user.IntentosFallidos >= MaxIntentosFallidos)
            {
                bloqueadoHasta = DateTime.UtcNow.Add(DuracionBloqueo).ToString("o");
                user.IntentosFallidos = 0;
            }
            await _usuarios.UpdateLoginAttemptsAsync(
                user.Uuid, user.IntentosFallidos, bloqueadoHasta, ct);

            if (bloqueadoHasta is not null)
                throw ApiException.Unauthorized(
                    "USER_LOCKED",
                    $"Cuenta bloqueada durante 15 minutos tras {MaxIntentosFallidos} intentos fallidos.");
            throw ApiException.Unauthorized("INVALID_CREDENTIALS", "Usuario o contraseña incorrectos.");
        }

        // Login OK: resetear contadores si estaban activos
        if (user.IntentosFallidos != 0 || !string.IsNullOrEmpty(user.BloqueadoHasta))
            await _usuarios.UpdateLoginAttemptsAsync(user.Uuid, 0, null, ct);

        var (token, expires) = _jwt.CreateFor(user);
        return new LoginResponse(token, expires, UsuarioDto.From(user));
    }

    public async Task ChangePasswordAsync(string userUuid, ChangePasswordRequest req,
        CancellationToken ct = default)
    {
        var user = await _usuarios.GetByUuidAsync(userUuid, ct)
            ?? throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");
        if (!BCrypt.Net.BCrypt.Verify(req.CurrentPassword, user.PasswordHash))
            throw ApiException.BadRequest("INVALID_CURRENT_PASSWORD", "Contraseña actual incorrecta.");

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(req.NewPassword, workFactor: 12);
        user.DebeCambiarPassword = false;
        await _usuarios.UpdateAsync(user, userUuid, ct);
    }
}