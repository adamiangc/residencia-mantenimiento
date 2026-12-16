using System.ComponentModel.DataAnnotations.Schema;

namespace Residencia.Shared.Models;

/// <summary>Registro de auditoría (PARTE 4.2). No se sincroniza con el móvil.</summary>
[Table("Historial")]
public class Historial
{
    public int Id { get; set; }
    public string FechaHora { get; set; } = "";
    public string Accion { get; set; } = "";
    public string Entidad { get; set; } = "";
    public string? EntidadId { get; set; }
    public string? Detalle { get; set; }
    public string? UsuarioUuid { get; set; }
}