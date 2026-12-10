using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("PuntosMuestreo")]
public class PuntoMuestreo : SyncableEntity
{
    public string Nombre { get; set; } = "";
}