using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Mantenimientos")]
public class Mantenimiento : SyncableEntity
{
    public string UbicacionUuid { get; set; } = "";
    public string Descripcion { get; set; } = "";
    public string? Fecha { get; set; }
    public string? FechaProgramada { get; set; }
    public string? Tecnico { get; set; }
    public bool Urgente { get; set; }
    public string Estado { get; set; } = "Pendiente";
    public string Tipo { get; set; } = "Preventivo";
    public string? Categoria { get; set; }
    public string? RecordatorioUuid { get; set; }
    public string? FinalizadoDesde { get; set; }
    public string? MotivoRechazo { get; set; }
    public string? PausadoHasta { get; set; }
}