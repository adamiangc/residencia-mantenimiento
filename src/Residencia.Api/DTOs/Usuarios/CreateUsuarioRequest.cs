namespace Residencia.Api.DTOs.Usuarios;

public sealed record CreateUsuarioRequest(
    string Username, string Password, string Rol,
    bool Activo = true, bool DebeCambiarPassword = true);