using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Residencia.Api.Contracts;
using Residencia.Api.Sync;

namespace Residencia.Api.Controllers;

[ApiController]
[Route("api/sync")]
[Authorize]
public sealed class SyncController : ControllerBase
{
    private readonly ISyncService _sync;
    public SyncController(ISyncService sync) => _sync = sync;

    private string CurrentActor =>
        User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value;

    [HttpPost]
    public async Task<ActionResult<ApiResult<SyncResponse>>> Post(
        [FromBody] SyncRequest req, CancellationToken ct)
    {
        var resp = await _sync.SyncAsync(req, CurrentActor, ct);
        return Ok(ApiResult<SyncResponse>.Success(resp));
    }
}