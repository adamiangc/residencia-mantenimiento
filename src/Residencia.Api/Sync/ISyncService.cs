namespace Residencia.Api.Sync;

public interface ISyncService
{
    Task<SyncResponse> SyncAsync(SyncRequest req, string actorUuid, CancellationToken ct = default);
}