using Residencia.Api.Auth;
using Residencia.Shared.Models;

namespace Residencia.Api.Tests.Fakes;

public sealed class FakeJwtTokenService : IJwtTokenService
{
    public (string token, DateTime expiresAtUtc) CreateFor(Usuario user)
        => ("fake-token-" + user.Username, DateTime.UtcNow.AddHours(12));
}