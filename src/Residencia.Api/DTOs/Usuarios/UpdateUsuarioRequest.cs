namespace Residencia.Api.DTOs.Usuarios;

public sealed record UpdateUsuarioRequest(
    string? Password, string Rol, bool Activo, bool DebeCambiarPassword);