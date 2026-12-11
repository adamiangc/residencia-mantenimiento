namespace Residencia.Api.Reports;

public interface IReportService
{
    Task<byte[]> MantenimientosAsync(string? inicio, string? fin, CancellationToken ct = default);
    Task<byte[]> InventarioAsync(CancellationToken ct = default);
    Task<byte[]> PpclMesAsync(string mes, CancellationToken ct = default);
    Task<byte[]> EstadisticasAsync(CancellationToken ct = default);
}