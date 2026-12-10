using Residencia.Api.DTOs.Auth;

namespace Residencia.Api.Services;

public interface IAuthService
{
    Task<LoginResponse> LoginAsync(LoginRequest req, CancellationToken ct = default);
    Task ChangePasswordAsync(string userUuid, ChangePasswordRequest req, CancellationToken ct = default);
}