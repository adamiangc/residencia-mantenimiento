using System.Text.Json;

namespace Residencia.Api.DTOs.Ppcl;

/// <summary>
/// Registro PPCL en formato "abierto": los campos comunes en propiedades
/// tipadas, y el resto en Datos (PuntoMuestreoUuid, Fecha, Mes, Firma, etc.).
/// </summary>
public sealed record PpclRecordDto(
    string Uuid,
    Dictionary<string, object?> Datos,
    string FechaCreacion,
    string FechaModificacion)
{
    public static PpclRecordDto From(IDictionary<string, object?> row)
    {
        var datos = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
        foreach (var kv in row)
        {
            if (kv.Key is "Uuid" or "FechaCreacion" or "FechaModificacion"
                or "CreadoPor" or "ModificadoPor" or "IsDeleted" or "DeletedAt"
                or "ServerSeq" or "Id") continue;
            datos[kv.Key] = kv.Value;
        }
        return new PpclRecordDto(
            (string)(row["Uuid"] ?? ""),
            datos,
            (string)(row["FechaCreacion"] ?? ""),
            (string)(row["FechaModificacion"] ?? ""));
    }
}

/// <summary>
/// Payload para crear/actualizar. Las claves se aceptan en PascalCase
/// (coinciden con la BD) o camelCase; el repositorio normaliza.
/// </summary>
public sealed record PpclRecordRequest(JsonElement Payload);

/// <summary>
/// Fila agregada de un mes: una entrada por tabla PPCL con sus registros.
/// </summary>
public sealed record PpclMesAgregado(
    string Mes,
    Dictionary<string, IReadOnlyList<PpclRecordDto>> PorTabla);