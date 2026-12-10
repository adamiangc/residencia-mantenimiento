using Residencia.Api.Auth;
using Residencia.Api.Contracts;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Auth;
using Residencia.Api.DTOs.Usuarios;

namespace Residencia.Api.Services;

public sealed class AuthService : IAuthService
{
    private readonly IUsuarioRepository _usuarios;
    private readonly IJwtTokenService _jwt;
    public AuthService(IUsuarioRepository usuarios, IJwtTokenService jwt) { _usuarios = usuarios; _jwt = jwt; }

    public async Task<LoginResponse> LoginAsync(LoginRequest req, CancellationToken ct = default)
    {
        var user = await _usuarios.GetByUsernameAsync(req.Username, ct);
        if (user is null || !user.Activo)
            throw ApiException.Unauthorized("INVALID_CREDENTIALS", "Usuario o contraseña incorrectos.");
        if (!BCrypt.Net.BCrypt.Verify(req.Password, user.PasswordHash))
            throw ApiException.Unauthorized("INVALID_CREDENTIALS", "Usuario o contraseña incorrectos.");

        var (token, expires) = _jwt.CreateFor(user);
        return new LoginResponse(token, expires, UsuarioDto.From(user));
    }

    public async Task ChangePasswordAsync(string userUuid, ChangePasswordRequest req, CancellationToken ct = default)
    {
        var user = await _usuarios.GetByUuidAsync(userUuid, ct)
            ?? throw ApiException.NotFound("USER_NOT_FOUND", "Usuario no encontrado.");
        if (!BCrypt.Net.BCrypt.Verify(req.CurrentPassword, user.PasswordHash))
            throw ApiException.BadRequest("INVALID_CURRENT_PASSWORD", "Contraseña actual incorrecta.");

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(req.NewPassword);
        user.DebeCambiarPassword = false;
        await _usuarios.UpdateAsync(user, userUuid, ct);
    }
}