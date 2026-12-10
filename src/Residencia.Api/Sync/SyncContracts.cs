using System.Text.Json;

namespace Residencia.Api.Sync;

/// <summary>Request del endpoint POST /api/sync.</summary>
public sealed record SyncRequest(
    long LastProSeq,
    long LastPpclSeq,
    List<SyncChange> Cambios);

/// <summary>Un cambio pendiente que envía el cliente.</summary>
public sealed record SyncChange(
    string Entidad,
    string Uuid,
    string Accion,                  // "upsert" | "delete"
    JsonElement? Payload,
    string UpdatedAt,               // ISO-8601 del cliente
    long? BaseServerSeq);           // seq del servidor que el cliente tenía visto

/// <summary>Resultado del sync para una BD.</summary>
public sealed record SyncChannelResult(
    IReadOnlyList<JsonElement> Cambios,
    IReadOnlyList<SyncBorrado> Borrados,
    long ServerSeq);

public sealed record SyncBorrado(
    string Entidad,
    string Uuid,
    string FechaBorrado,
    long ServerSeq);

/// <summary>Conflicto detectado al aplicar un cambio (servidor gana).</summary>
public sealed record SyncConflict(
    string Entidad,
    string Uuid,
    string Motivo,                  // "SERVER_WINS", "CLIENT_WINS" (informativo)
    long ServerSeq);

public sealed record SyncResponse(
    string ServerTime,
    SyncChannelResult Pro,
    SyncChannelResult Ppcl,
    IReadOnlyList<SyncConflict> Conflictos);