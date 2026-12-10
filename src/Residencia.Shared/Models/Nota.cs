using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Notas")]
public class Nota : SyncableEntity
{
    public string Titulo { get; set; } = "";
    public string? Descripcion { get; set; }
    public string? Fecha { get; set; }
    public string? Hora { get; set; }
    public string Prioridad { get; set; } = "media";
    public string? UbicacionUuid { get; set; }
    public bool Completada { get; set; }
    public string? PausadoHasta { get; set; }
}