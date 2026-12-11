using System.Text.Json;
using Dapper;
using Residencia.Api.Contracts;
using Residencia.Api.DTOs.Ppcl;
using Residencia.Api.Sync;

namespace Residencia.Api.Data;

public sealed class PpclRepository : IPpclRepository
{
    private readonly IDatabaseService _db;
    private readonly ISyncClock _clock;
    public PpclRepository(IDatabaseService db, ISyncClock clock) { _db = db; _clock = clock; }

    private static SyncEntityMeta GetMeta(string entidad)
    {
        if (!SyncRegistry.Entities.TryGetValue(entidad, out var meta) || !meta.EsPpcl)
            throw ApiException.NotFound("PPCL_TABLA_NOT_FOUND",
                $"La tabla PPCL '{entidad}' no existe.");
        return meta;
    }

    public async Task<(IReadOnlyList<PpclRecordDto> items, long total)> GetPagedAsync(
        string entidad, string? mes, PagedQuery p, CancellationToken ct = default)
    {
        var meta = GetMeta(entidad);
        var where = new List<string> { "IsDeleted = 0" };
        if (!string.IsNullOrWhiteSpace(mes)) where.Add("Mes = @mes");
        var whereSql = "WHERE " + string.Join(" AND ", where);

        using var conn = _db.CreatePpclConnection();
        var total = await conn.ExecuteScalarAsync<long>(
            $"SELECT COUNT(*) FROM {meta.Table} {whereSql}", new { mes });

        var rows = await conn.QueryAsync(
            $"SELECT * FROM {meta.Table} {whereSql} " +
            "ORDER BY Fecha DESC, FechaCreacion DESC LIMIT @take OFFSET @skip",
            new { mes, take = p.PageSize, skip = p.Offset });

        var list = rows.Select(r => PpclRecordDto.From((IDictionary<string, object?>)r)).ToList();
        return (list, total);
    }

    public async Task<PpclRecordDto?> GetByUuidAsync(
        string entidad, string uuid, CancellationToken ct = default)
    {
        var meta = GetMeta(entidad);
        using var conn = _db.CreatePpclConnection();
        var row = await conn.QuerySingleOrDefaultAsync(
            $"SELECT * FROM {meta.Table} WHERE Uuid = @uuid AND IsDeleted = 0",
            new { uuid });
        return row is null ? null : PpclRecordDto.From((IDictionary<string, object?>)row);
    }

    public async Task<PpclRecordDto> InsertAsync(
        string entidad, PpclRecordRequest req, string actor, CancellationToken ct = default)
    {
        var meta = GetMeta(entidad);
        var dict = PayloadToParams(meta, req.Payload);
        var uuid = Guid.NewGuid().ToString();
        var seq = _clock.NextPpcl();
        var now = DateTime.UtcNow.ToString("O");

        var cols = new List<string> { "Uuid" };
        var vals = new List<string> { "@Uuid" };
        foreach (var col in meta.Columns) { cols.Add(col); vals.Add("@" + col); }
        cols.AddRange(new[] { "FechaCreacion", "FechaModificacion", "CreadoPor",
                              "ModificadoPor", "IsDeleted", "DeletedAt", "ServerSeq" });
        vals.AddRange(new[] { "@now", "@now", "@actor", "@actor", "0", "NULL", "@seq" });

        dict["Uuid"] = uuid; dict["now"] = now; dict["actor"] = actor; dict["seq"] = seq;

        using var conn = _db.CreatePpclConnection();
        var sql = $"INSERT INTO {meta.Table} ({string.Join(",", cols)}) " +
                  $"VALUES ({string.Join(",", vals)});";
        await conn.ExecuteAsync(sql, dict);

        return (await GetByUuidAsync(entidad, uuid, ct))!;
    }

    public async Task<PpclRecordDto> UpdateAsync(
        string entidad, string uuid, PpclRecordRequest req, string actor,
        CancellationToken ct = default)
    {
        var meta = GetMeta(entidad);
        var dict = PayloadToParams(meta, req.Payload);
        var seq = _clock.NextPpcl();
        var now = DateTime.UtcNow.ToString("O");

        var sets = new List<string>();
        foreach (var col in meta.Columns) sets.Add($"{col} = @{col}");
        sets.Add("FechaModificacion = @now");
        sets.Add("ModificadoPor = @actor");
        sets.Add("ServerSeq = @seq");

        dict["Uuid"] = uuid; dict["now"] = now; dict["actor"] = actor; dict["seq"] = seq;

        using var conn = _db.CreatePpclConnection();
        var rows = await conn.ExecuteAsync(
            $"UPDATE {meta.Table} SET {string.Join(", ", sets)} " +
            "WHERE Uuid = @Uuid AND IsDeleted = 0;", dict);
        if (rows == 0) throw ApiException.NotFound("PPCL_NOT_FOUND", "Registro PPCL no encontrado.");

        return (await GetByUuidAsync(entidad, uuid, ct))!;
    }

    public async Task DeleteAsync(
        string entidad, string uuid, string actor, CancellationToken ct = default)
    {
        var meta = GetMeta(entidad);
        var seq = _clock.NextPpcl();
        var now = DateTime.UtcNow.ToString("O");

        using var conn = _db.CreatePpclConnection();
        using var tx = conn.BeginTransaction();

        var rows = await conn.ExecuteAsync(
            $"""
             UPDATE {meta.Table} SET IsDeleted = 1, DeletedAt = @now,
               FechaModificacion = @now, ModificadoPor = @actor, ServerSeq = @seq
             WHERE Uuid = @uuid AND IsDeleted = 0;
             """, new { uuid, now, actor, seq }, tx);
        if (rows == 0) throw ApiException.NotFound("PPCL_NOT_FOUND", "Registro PPCL no encontrado.");

        await conn.ExecuteAsync(
            """
            INSERT INTO Borrados (SyncId, Entidad, Uuid, FechaBorrado, ServerSeq)
            VALUES (@syncId, @entidad, @uuid, @now, @seq);
            """, new
            {
                syncId = Guid.NewGuid().ToString("N"),
                entidad = meta.Entidad,
                uuid,
                now,
                seq
            }, tx);
        tx.Commit();
    }

    public async Task<PpclMesAgregado> GetMesAsync(string mes, CancellationToken ct = default)
    {
        var porTabla = new Dictionary<string, IReadOnlyList<PpclRecordDto>>();
        using var conn = _db.CreatePpclConnection();

        foreach (var meta in SyncRegistry.Entities.Values.Where(e => e.EsPpcl))
        {
            var rows = await conn.QueryAsync(
                $"SELECT * FROM {meta.Table} WHERE Mes = @mes AND IsDeleted = 0 " +
                "ORDER BY Fecha DESC;", new { mes });
            var list = rows.Select(r => PpclRecordDto.From((IDictionary<string, object?>)r)).ToList();
            porTabla[meta.Entidad] = list;
        }

        return new PpclMesAgregado(mes, porTabla);
    }

    // ------------------------------------------------------------------
    private static Dictionary<string, object?> PayloadToParams(
      SyncEntityMeta meta, JsonElement payload)
    {
        if (payload.ValueKind != JsonValueKind.Object)
            throw ApiException.BadRequest("PAYLOAD_INVALID",
                "El cuerpo de la petición debe ser un objeto JSON con los campos del registro.");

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
}