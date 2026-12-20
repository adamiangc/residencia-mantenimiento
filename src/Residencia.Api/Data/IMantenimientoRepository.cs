using Residencia.Api.Contracts;
using Residencia.Shared.Models;

namespace Residencia.Api.Data;

public interface IMantenimientoRepository
{
    Task<(IReadOnlyList<Mantenimiento> items, long total)> GetPagedAsync(
        PagedQuery p, string? estado, string? fechaInicio, string? fechaFin,
        string? tecnico, CancellationToken ct = default);
    Task<Mantenimiento?> GetByUuidAsync(string uuid, CancellationToken ct = default);
    Task<Mantenimiento> InsertAsync(Mantenimiento m, string actor, CancellationToken ct = default);
    Task<Mantenimiento> UpdateAsync(Mantenimiento m, string actor, CancellationToken ct = default);
    Task<Mantenimiento> FinalizarAsync(string uuid, string finalizadoDesde, string actor, CancellationToken ct = default);
    Task<Mantenimiento> RechazarAsync(string uuid, string motivo, string actor, CancellationToken ct = default);
    Task DeleteAsync(string uuid, string actor, CancellationToken ct = default);
}