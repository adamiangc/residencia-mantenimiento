using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Borrados")]
public class Borrado
{
    public string SyncId { get; set; } = Guid.NewGuid().ToString("N");
    public string Entidad { get; set; } = "";
    public string Uuid { get; set; } = "";
    public string FechaBorrado { get; set; } = DateTime.UtcNow.ToString("O");
    public long ServerSeq { get; set; }
}