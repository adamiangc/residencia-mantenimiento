using Residencia.Api.Contracts;
using Residencia.Api.DTOs.Ppcl;

namespace Residencia.Api.Data;

public interface IPpclRepository
{
    Task<(IReadOnlyList<PpclRecordDto> items, long total)> GetPagedAsync(
        string entidad, string? mes, PagedQuery p, CancellationToken ct = default);

    Task<PpclRecordDto?> GetByUuidAsync(
        string entidad, string uuid, CancellationToken ct = default);

    Task<PpclRecordDto> InsertAsync(
        string entidad, PpclRecordRequest req, string actor, CancellationToken ct = default);

    Task<PpclRecordDto> UpdateAsync(
        string entidad, string uuid, PpclRecordRequest req, string actor,
        CancellationToken ct = default);

    Task DeleteAsync(
        string entidad, string uuid, string actor, CancellationToken ct = default);

    Task<PpclMesAgregado> GetMesAsync(string mes, CancellationToken ct = default);
}