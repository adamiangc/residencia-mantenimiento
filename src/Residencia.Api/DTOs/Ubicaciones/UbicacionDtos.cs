using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Ubicaciones;

public sealed record UbicacionDto(
    string Uuid, string Nombre, string? Planta, string? Tipo, string? Semaforo,
    string FechaCreacion, string FechaModificacion)
{
    public static UbicacionDto From(Ubicacion u) => new(
        u.Uuid, u.Nombre, u.Planta, u.Tipo, u.Semaforo,
        u.FechaCreacion, u.FechaModificacion);
}

public sealed record CreateUbicacionRequest(
    string Nombre, string? Planta, string? Tipo, string? Semaforo);

public sealed record UpdateUbicacionRequest(
    string Nombre, string? Planta, string? Tipo, string? Semaforo);