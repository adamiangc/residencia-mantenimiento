using Residencia.Api.DTOs.Dashboard;

namespace Residencia.Api.Services;

public interface IDashboardService
{
    Task<DashboardDto> GetAsync(CancellationToken ct = default);
}