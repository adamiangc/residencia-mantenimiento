using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Usuarios;

public sealed record UsuarioDto(
    string Uuid, string Username, string Rol, bool Activo, bool DebeCambiarPassword,
    string FechaCreacion, string FechaModificacion)
{
    public static UsuarioDto From(Usuario u) => new(
        u.Uuid, u.Username, u.Rol, u.Activo, u.DebeCambiarPassword,
        u.FechaCreacion, u.FechaModificacion);
}