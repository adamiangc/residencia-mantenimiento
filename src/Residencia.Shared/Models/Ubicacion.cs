using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Ubicaciones")]
public class Ubicacion : SyncableEntity
{
    public string Nombre { get; set; } = "";
    public string? Planta { get; set; }
    public string? Tipo { get; set; }
    public string? Semaforo { get; set; }
}