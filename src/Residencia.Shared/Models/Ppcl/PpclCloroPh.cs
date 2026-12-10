using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclCloroPh")]
public class PpclCloroPh : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public string Fecha { get; set; } = "";
    public double? Cloro { get; set; }
    public double? Ph { get; set; }
    public string? Medidas { get; set; }
    public string? PuntoRevisado { get; set; }
    public string? Estado { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}