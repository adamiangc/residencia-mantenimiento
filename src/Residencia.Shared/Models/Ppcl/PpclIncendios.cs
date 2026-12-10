using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclIncendios")]
public class PpclIncendios : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public string Fecha { get; set; } = "";
    public double? Temperatura { get; set; }
    public double? Cloro { get; set; }
    public double? Ph { get; set; }
    public string? Medidas { get; set; }
    public string? Estado { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}