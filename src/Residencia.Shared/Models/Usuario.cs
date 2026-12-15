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

    // --- 4.1: bloqueo tras intentos fallidos ---
    public int IntentosFallidos { get; set; }
    /// <summary>ISO-8601 UTC hasta cuándo está bloqueada la cuenta, o null si no bloqueada.</summary>
    public string? BloqueadoHasta { get; set; }
}