using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.DTOs.Dashboard;
using Residencia.Api.Services;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/dashboard")]
[Authorize]
public sealed class DashboardController : ControllerBase
{
    private readonly IDashboardService _service;
    public DashboardController(IDashboardService service) => _service = service;

    [HttpGet]
    public async Task<ActionResult<ApiResult<DashboardDto>>> Get(CancellationToken ct)
    {
        var data = await _service.GetAsync(ct);
        return Ok(ApiResult<DashboardDto>.Success(data));
    }
}