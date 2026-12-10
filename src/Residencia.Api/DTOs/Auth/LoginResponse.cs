using Residencia.Api.DTOs.Usuarios;

namespace Residencia.Api.DTOs.Auth;

public sealed record LoginResponse(string Token, DateTime ExpiresAtUtc, UsuarioDto User);