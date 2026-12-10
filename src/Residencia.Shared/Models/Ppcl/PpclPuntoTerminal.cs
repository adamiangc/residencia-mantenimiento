using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclPuntosTerminales")]
public class PpclPuntoTerminal : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public string Fecha { get; set; } = "";
    public double? TFria { get; set; }
    public double? TCal { get; set; }
    public double? Cloro { get; set; }
    public string? Estado { get; set; }
    public string? Observaciones { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}