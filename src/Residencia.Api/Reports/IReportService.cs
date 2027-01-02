namespace Residencia.Api.Reports;

public interface IReportService
{
    Task<byte[]> MantenimientosAsync(string? inicio, string? fin, CancellationToken ct = default);
    Task<byte[]> PreventivosAsync(string? inicio, string? fin, CancellationToken ct = default);
    Task<byte[]> IncidenciasAsync(string? inicio, string? fin, CancellationToken ct = default);
    Task<byte[]> InventarioAsync(CancellationToken ct = default);
    Task<byte[]> UbicacionesAsync(CancellationToken ct = default);
    Task<byte[]> ContactosAsync(CancellationToken ct = default);
    Task<byte[]> PpclMesAsync(string mes, CancellationToken ct = default);
    Task<byte[]> EstadisticasAsync(CancellationToken ct = default);
}