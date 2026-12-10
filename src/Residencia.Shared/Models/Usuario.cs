using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

[Table("Usuarios")]
public class Usuario : SyncableEntity
{
    public string Username { get; set; } = "";
    public string PasswordHash { get; set; } = "";
    public string Rol { get; set; } = "Tecnico";
    public bool Activo { get; set; } = true;
    public bool DebeCambiarPassword { get; set; }
}