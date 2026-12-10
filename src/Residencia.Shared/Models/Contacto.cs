using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Contactos")]
public class Contacto : SyncableEntity
{
    public string Nombre { get; set; } = "";
    public string? Empresa { get; set; }
    public string? Telefono { get; set; }
    public string? Email { get; set; }
    public string? Notas { get; set; }
}