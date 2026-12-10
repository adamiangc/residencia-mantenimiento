namespace Residencia.Shared.Models;

public abstract class SyncableEntity
{
    public long Id { get; set; }
    public string Uuid { get; set; } = Guid.NewGuid().ToString();
    public string FechaCreacion { get; set; } = DateTime.UtcNow.ToString("O");
    public string FechaModificacion { get; set; } = DateTime.UtcNow.ToString("O");
    public string? CreadoPor { get; set; }
    public string? ModificadoPor { get; set; }
    public bool IsDeleted { get; set; }
    public string? DeletedAt { get; set; }
    public long ServerSeq { get; set; }
}