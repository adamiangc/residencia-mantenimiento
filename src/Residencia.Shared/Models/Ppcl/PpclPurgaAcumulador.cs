using System.ComponentModel.DataAnnotations.Schema;
using Residencia.Shared.Models;

namespace Residencia.Shared.Models.Ppcl;

[Table("PpclPurgaAcumulador")]
public class PpclPurgaAcumulador : SyncableEntity
{
    public string PuntoMuestreoUuid { get; set; } = "";
    public int? Semana { get; set; }
    public string Fecha { get; set; } = "";
    public string? Observaciones { get; set; }
    public string? Medidas { get; set; }
    public string? Estado { get; set; }
    public string? Firma { get; set; }
    public string? Mes { get; set; }
}