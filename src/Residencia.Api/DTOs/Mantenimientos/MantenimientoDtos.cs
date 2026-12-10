using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Mantenimientos;

public sealed record MantenimientoDto(
    string Uuid, string UbicacionUuid, string Descripcion,
    string? Fecha, string? FechaProgramada, string? Tecnico,
    bool Urgente, string Estado, string Tipo, string? Categoria,
    string? RecordatorioUuid, string? FinalizadoDesde, string? MotivoRechazo,
    string? PausadoHasta, string FechaCreacion, string FechaModificacion)
{
    public static MantenimientoDto From(Mantenimiento m) => new(
        m.Uuid, m.UbicacionUuid, m.Descripcion, m.Fecha, m.FechaProgramada, m.Tecnico,
        m.Urgente, m.Estado, m.Tipo, m.Categoria, m.RecordatorioUuid,
        m.FinalizadoDesde, m.MotivoRechazo, m.PausadoHasta,
        m.FechaCreacion, m.FechaModificacion);
}

public sealed record CreateMantenimientoRequest(
    string UbicacionUuid, string Descripcion,
    string? Fecha, string? FechaProgramada, string? Tecnico,
    bool Urgente, string Tipo, string? Categoria, string? RecordatorioUuid);

public sealed record UpdateMantenimientoRequest(
    string UbicacionUuid, string Descripcion,
    string? Fecha, string? FechaProgramada, string? Tecnico,
    bool Urgente, string Estado, string Tipo, string? Categoria,
    string? RecordatorioUuid, string? PausadoHasta);

public sealed record FinalizarMantenimientoRequest(string? FinalizadoDesde);
public sealed record RechazarMantenimientoRequest(string MotivoRechazo);