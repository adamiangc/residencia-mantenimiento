using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclAperturaSemanal")]
public class PpclAperturaSemanal : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public int? Semana { get; set; }
    public string Fecha { get; set; } = "";
    public string? Observaciones { get; set; }
    public string? Medidas { get; set; }
    public string? PuntosAbiertos { get; set; }
    public string? Estado { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}