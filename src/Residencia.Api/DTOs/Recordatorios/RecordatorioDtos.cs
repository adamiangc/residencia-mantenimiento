using Residencia.Shared.Models;

namespace Residencia.Api.DTOs.Recordatorios;

public sealed record RecordatorioDto(
    string Uuid, string? Fecha, string UbicacionUuid, string? Tipo,
    string? Periodicidad, string? Descripcion, bool Activo, string? PausadoHasta,
    string FechaCreacion, string FechaModificacion)
{
    public static RecordatorioDto From(Recordatorio r) => new(
        r.Uuid, r.Fecha, r.UbicacionUuid, r.Tipo, r.Periodicidad, r.Descripcion,
        r.Activo, r.PausadoHasta, r.FechaCreacion, r.FechaModificacion);
}

public sealed record CreateRecordatorioRequest(
    string UbicacionUuid, string? Fecha, string? Tipo,
    string? Periodicidad, string? Descripcion);

public sealed record UpdateRecordatorioRequest(
    string UbicacionUuid, string? Fecha, string? Tipo,
    string? Periodicidad, string? Descripcion, bool Activo, string? PausadoHasta);