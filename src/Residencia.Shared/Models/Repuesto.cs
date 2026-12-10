using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Repuestos")]
public class Repuesto : SyncableEntity
{
    public string Codigo { get; set; } = "";
    public string Nombre { get; set; } = "";
    public int Stock { get; set; }
    public int Minimo { get; set; }
}