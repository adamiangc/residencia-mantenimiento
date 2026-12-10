using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Recordatorios")]
public class Recordatorio : SyncableEntity
{
    public string? Fecha { get; set; }
    public string UbicacionUuid { get; set; } = "";
    public string? Tipo { get; set; }
    public string? Periodicidad { get; set; }
    public string? Descripcion { get; set; }
    public bool Activo { get; set; } = true;
    public string? PausadoHasta { get; set; }
}