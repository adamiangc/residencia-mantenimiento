using Residencia.Shared.Models;

namespace Residencia.Api.Auth;

public interface IJwtTokenService
{
    (string token, DateTime expiresAtUtc) CreateFor(Usuario user);
}