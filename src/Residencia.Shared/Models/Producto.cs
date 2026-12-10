using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Productos")]
public class Producto : SyncableEntity
{
    public string Codigo { get; set; } = "";
    public string Descripcion { get; set; } = "";
    public int Stock { get; set; }
    public int Minimo { get; set; }
}