using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclTurbidez")]
public class PpclTurbidez : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public int? Semana { get; set; }
    public string Fecha { get; set; } = "";
    public double? TurbidezFria { get; set; }
    public double? TurbidezCal { get; set; }
    public string? Medidas { get; set; }
    public string? PuntoRevisado { get; set; }
    public string? Estado { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}