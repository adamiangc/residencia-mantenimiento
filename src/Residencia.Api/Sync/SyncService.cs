using System.Text.Json;
using Dapper;
using Microsoft.Data.Sqlite;
using Residencia.Api.Contracts;
using Residencia.Api.Data;

namespace Residencia.Api.Sync;

public sealed class SyncService : ISyncService
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    private readonly ILogger<SyncService> _logger;

    public SyncService(IDatabaseService db, ISyncClock clock, ILogger<SyncService> logger)
    {
        _db = db; _clock = clock; _logger = logger;
    }

    public async Task<SyncResponse> SyncAsync(SyncRequest req, string actorUuid, CancellationToken ct = default)
    {
        var conflictos = new List<SyncConflict>();

        foreach (var cambio in req.Cambios)
        {
            if (!SyncRegistry.Entities.TryGetValue(cambio.Entidad, out var meta))
            {
                _logger.LogWarning("Sync: entidad desconocida '{Entidad}', ignorada.", cambio.Entidad);
                continue;
            }

            var result = await ApplyChangeAsync(meta, cambio, actorUuid, ct);
            if (result is not null) conflictos.Add(result);
        }

        var pro = await BuildChannelResultAsync(req.LastProSeq, esPpcl: false, ct);
        var ppcl = await BuildChannelResultAsync(req.LastPpclSeq, esPpcl: true, ct);

        return new SyncResponse(
            ServerTime: DateTime.UtcNow.ToString("O"),
            Pro: pro,
            Ppcl: ppcl,
            Conflictos: conflictos);
    }

    // ====================================================================
    // Aplicar UN cambio (upsert o delete). El server_seq se incrementa
    // dentro de la MISMA transacción para evitar locks entre conexiones.
    // ====================================================================
    private async Task<SyncConflict?> ApplyChangeAsync(
        SyncEntityMeta meta, SyncChange cambio, string actor, CancellationToken ct)
    {
        using var conn = meta.EsPpcl ? _db.CreatePpclConnection() : _db.CreateProConnection();
        using var tx = conn.BeginTransaction();

        var currentSeq = await conn.ExecuteScalarAsync<long?>(new CommandDefinition(
            $"SELECT ServerSeq FROM {meta.Table} WHERE Uuid = @uuid;",
            new { uuid = cambio.Uuid }, tx, cancellationToken: ct));

        var isDelete = cambio.Accion.Equals("delete", StringComparison.OrdinalIgnoreCase);

        // ---------------- DELETE ----------------
        if (isDelete)
        {
            if (currentSeq is null) { tx.Commit(); return null; }

            if (cambio.BaseServerSeq is null || cambio.BaseServerSeq.Value < currentSeq.Value)
            {
                tx.Rollback();
                return new SyncConflict(cambio.Entidad, cambio.Uuid, "SERVER_WINS", currentSeq.Value);
            }

            var seq = await IncrementSeqAsync(conn, tx, ct);
            var now = DateTime.UtcNow.ToString("O");

            await conn.ExecuteAsync(new CommandDefinition(
                $"""
                 UPDATE {meta.Table}
                    SET IsDeleted = 1, DeletedAt = @now,
                        FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
                  WHERE Uuid = @uuid AND IsDeleted = 0;
                 """,
                new { uuid = cambio.Uuid, now, actor, seq }, tx, cancellationToken: ct));

            await conn.ExecuteAsync(new CommandDefinition(
                """
                INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
                VALUES (@syncId, @entidad, @uuid, @now, @seq);
                """,
                new
                {
                    syncId = Guid.NewGuid().ToString("N"),
                    entidad = meta.Entidad,
                    uuid = cambio.Uuid,
                    now,
                    seq
                }, tx, cancellationToken: ct));

            tx.Commit();
            return null;
        }

        // ---------------- UPSERT ----------------
        if (cambio.Payload is null)
            throw ApiException.BadRequest("SYNC_NO_PAYLOAD", "Upsert sin payload.");

        if (currentSeq is not null &&
            (cambio.BaseServerSeq is null || cambio.BaseServerSeq.Value < currentSeq.Value))
        {
            tx.Rollback();
            return new SyncConflict(cambio.Entidad, cambio.Uuid, "SERVER_WINS", currentSeq.Value);
        }

        var paramsDict = PayloadToParameters(meta, cambio.Payload.Value);
        var newSeq = await IncrementSeqAsync(conn, tx, ct);
        var nowIso = DateTime.UtcNow.ToString("O");

        if (currentSeq is null)
        {
            var cols = new List<string> { "Uuid" };
            var vals = new List<string> { "@Uuid" };
            foreach (var col in meta.Columns) { cols.Add(col); vals.Add("@" + col); }

            cols.AddRange(new[] { "FechaCreacion", "FechaModificacion", "CreadoPor",
                                   "ModificadoPor", "IsDeleted", "DeletedAt", "ServerSeq" });
            vals.AddRange(new[] { "@nowIso", "@nowIso", "@actor",
                                   "@actor", "0", "NULL", "@seq" });

            paramsDict["Uuid"] = cambio.Uuid;
            paramsDict["nowIso"] = nowIso;
            paramsDict["actor"] = actor;
            paramsDict["seq"] = newSeq;

            var sql = $"INSERT INTO {meta.Table} ({string.Join(",", cols)}) " +
                      $"VALUES ({string.Join(",", vals)});";
            await conn.ExecuteAsync(new CommandDefinition(sql, paramsDict, tx, cancellationToken: ct));
        }
        else
        {
            var sets = new List<string>();
            foreach (var col in meta.Columns) sets.Add($"{col} = @{col}");
            sets.Add("FechaModificacion = @nowIso");
            sets.Add("ModificadoPor = @actor");
            sets.Add("ServerSeq = @seq");

            paramsDict["Uuid"] = cambio.Uuid;
            paramsDict["nowIso"] = nowIso;
            paramsDict["actor"] = actor;
            paramsDict["seq"] = newSeq;

            var sql = $"UPDATE {meta.Table} SET {string.Join(", ", sets)} " +
                      $"WHERE Uuid = @Uuid AND IsDeleted = 0;";
            await conn.ExecuteAsync(new CommandDefinition(sql, paramsDict, tx, cancellationToken: ct));
        }

        tx.Commit();
        return null;
    }

    // ====================================================================
    // Cambios + borrados desde un seq, para una BD.
    // ====================================================================
    private async Task<SyncChannelResult> BuildChannelResultAsync(
        long since, bool esPpcl, CancellationToken ct)
    {
        var cambios = new List<JsonElement>();
        var borrados = new List<SyncBorrado>();

        using var conn = esPpcl ? _db.CreatePpclConnection() : _db.CreateProConnection();
        var currentSeq = esPpcl ? _clock.PeekPpcl() : _clock.PeekPro();

        foreach (var meta in SyncRegistry.Entities.Values.Where(e => e.EsPpcl == esPpcl))
        {
            var rows = await conn.QueryAsync(new CommandDefinition(
                $"SELECT * FROM {meta.Table} WHERE ServerSeq > @since AND IsDeleted = 0;",
                new { since }, cancellationToken: ct));

            foreach (var row in rows)
            {
                var dict = (IDictionary<string, object?>)row;
                dict["Entidad"] = meta.Entidad;          // ← esta línea
                cambios.Add(ToJsonElement(dict));
            }

            var tombs = await conn.QueryAsync<SyncBorrado>(new CommandDefinition(
                """
                SELECT Entidad, Uuid, FechaBorrado, ServerSeq
                  FROM Borrados
                 WHERE ServerSeq > @since AND Entidad = @entidad;
                """,
                new { since, entidad = meta.Entidad }, cancellationToken: ct));
            borrados.AddRange(tombs);
        }

        return new SyncChannelResult(cambios, borrados, currentSeq);
    }

    // ====================================================================
    // Helpers
    // ====================================================================
    private static Dictionary<string, object?> PayloadToParameters(
        SyncEntityMeta meta, JsonElement payload)
    {
        if (payload.ValueKind != JsonValueKind.Object)
            throw ApiException.BadRequest("PAYLOAD_INVALID",
                "El payload debe ser un objeto JSON.");

        var dict = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
        foreach (var col in meta.Columns)
        {
            JsonElement v;
            if (!payload.TryGetProperty(col, out v) &&
                !payload.TryGetProperty(ToCamel(col), out v))
            {
                dict[col] = null;
                continue;
            }
            dict[col] = v.ValueKind switch
            {
                JsonValueKind.String => v.GetString(),
                JsonValueKind.Number => v.TryGetInt64(out var l) ? l : v.GetDouble(),
                JsonValueKind.True => true,
                JsonValueKind.False => false,
                JsonValueKind.Null => null,
                _ => v.ToString()
            };
        }
        return dict;
    }

    private static string ToCamel(string s) =>
        string.IsNullOrEmpty(s) ? s : char.ToLowerInvariant(s[0]) + s[1..];

    private static JsonElement ToJsonElement(IDictionary<string, object?> dict)
    {
        var obj = new Dictionary<string, object?>(dict.Count);
        foreach (var kv in dict)
        {
            if (kv.Key.StartsWith("Id", StringComparison.OrdinalIgnoreCase) &&
                kv.Key.Length > 2 && char.IsUpper(kv.Key[2])) continue;
            obj[ToCamel(kv.Key)] = kv.Value;
        }
        using var doc = JsonDocument.Parse(JsonSerializer.Serialize(obj));
        return doc.RootElement.Clone();
    }

    // ÚNICO IncrementSeqAsync del fichero. Incrementa sync_seq dentro
    // de la transacción en curso para evitar deadlocks entre conexiones.
    private static async Task<long> IncrementSeqAsync(
        SqliteConnection conn, SqliteTransaction tx, CancellationToken ct)
    {
        await conn.ExecuteAsync(new CommandDefinition(
            "UPDATE sync_seq SET value = value + 1 WHERE name = 'global';",
            transaction: tx, cancellationToken: ct));
        return await conn.ExecuteScalarAsync<long>(new CommandDefinition(
            "SELECT value FROM sync_seq WHERE name = 'global';",
            transaction: tx, cancellationToken: ct));
    }
}