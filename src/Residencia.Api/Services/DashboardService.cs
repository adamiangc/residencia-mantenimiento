using Dapper;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Dashboard;

namespace Residencia.Api.Services;

public sealed class DashboardService : IDashboardService
{
    private readonly IDatabaseService _db;
    private readonly IPpclRepository _ppcl;

    public DashboardService(IDatabaseService db, IPpclRepository ppcl)
    {
        _db = db;
        _ppcl = ppcl;
    }

    public async Task<DashboardDto> GetAsync(CancellationToken ct = default)
    {
        // Fechas en formato "yyyy-MM-dd" (ISO) para comparar en SQLite.
        var hoy = DateTime.Now.Date;
        var hoyStr = hoy.ToString("yyyy-MM-dd");
        var en7Str = hoy.AddDays(7).ToString("yyyy-MM-dd");
        var mesActual = hoy.ToString("yyyy-MM");

        var (mantenimientos, inventario, recordatorios) = await Task.Run(async () =>
        {
            using var conn = _db.CreateProConnection();

            // ----------------- Mantenimientos -----------------
            var mantStats = await conn.QueryFirstAsync<(long total, long pend, long curso, long fin, long urg, long venc, long prox)>(
                """
                SELECT
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 THEN 1 ELSE 0 END), 0)                                AS total,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Estado = 'Pendiente' THEN 1 ELSE 0 END), 0)       AS pend,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Estado = 'EnCurso'  THEN 1 ELSE 0 END), 0)        AS curso,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Estado = 'Finalizado' THEN 1 ELSE 0 END), 0)      AS fin,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Urgente = 1 AND Estado IN ('Pendiente','EnCurso') THEN 1 ELSE 0 END), 0) AS urg,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Estado = 'Pendiente' AND FechaProgramada IS NOT NULL AND FechaProgramada < @hoy THEN 1 ELSE 0 END), 0) AS venc,
                  IFNULL(SUM(CASE WHEN IsDeleted = 0 AND Estado IN ('Pendiente','EnCurso') AND FechaProgramada IS NOT NULL AND FechaProgramada BETWEEN @hoy AND @en7 THEN 1 ELSE 0 END), 0) AS prox
                FROM Mantenimientos;
                """,
                new { hoy = hoyStr, en7 = en7Str });

            var mantRows = (await conn.QueryAsync(
                """
                SELECT m.Uuid, m.Descripcion,
                       u.Nombre AS UbicacionNombre,
                       m.FechaProgramada, m.Estado, m.Tipo,
                       m.Urgente
                FROM Mantenimientos m
                LEFT JOIN Ubicaciones u ON u.Uuid = m.UbicacionUuid
                WHERE m.IsDeleted = 0
                  AND m.Estado IN ('Pendiente','EnCurso')
                  AND m.FechaProgramada IS NOT NULL
                ORDER BY m.Urgente DESC, m.FechaProgramada ASC
                LIMIT 8;
                """)).ToList();

            var mantProximos = mantRows.Select(r =>
            {
                var d = (IDictionary<string, object?>)r;
                return new MantenimientoResumenDto(
                    Uuid: (string)(d["Uuid"] ?? ""),
                    Descripcion: (string)(d["Descripcion"] ?? ""),
                    UbicacionNombre: d["UbicacionNombre"]?.ToString(),
                    FechaProgramada: d["FechaProgramada"]?.ToString(),
                    Estado: (string)(d["Estado"] ?? ""),
                    Urgente: Convert.ToInt64(d["Urgente"] ?? 0) != 0,
                    Tipo: (string)(d["Tipo"] ?? ""));
            }).ToList();

            var mantenimientos = new DashboardMantenimientos(
                Total: (int)mantStats.total,
                Pendientes: (int)mantStats.pend,
                EnCurso: (int)mantStats.curso,
                Finalizados: (int)mantStats.fin,
                Urgentes: (int)mantStats.urg,
                Vencidos: (int)mantStats.venc,
                Proximos7Dias: (int)mantStats.prox,
                Proximos: mantProximos);

            // ----------------- Inventario -----------------
            var alertasRaw = (await conn.QueryAsync(
                """
                SELECT 'Producto' AS Tipo, Codigo, Descripcion, Stock, Minimo
                FROM Productos WHERE IsDeleted = 0 AND Stock <= Minimo
                UNION ALL
                SELECT 'Repuesto', Codigo, Nombre, Stock, Minimo
                FROM Repuestos WHERE IsDeleted = 0 AND Stock <= Minimo
                ORDER BY Tipo, Descripcion
                LIMIT 15;
                """)).ToList();

            var alertas = alertasRaw.Select(r =>
            {
                var d = (IDictionary<string, object?>)r;
                return new InventarioAlertaDto(
                    Tipo: (string)(d["Tipo"] ?? ""),
                    Codigo: (string)(d["Codigo"] ?? ""),
                    Descripcion: (string)(d["Descripcion"] ?? ""),
                    Stock: (int)Convert.ToInt64(d["Stock"] ?? 0),
                    Minimo: (int)Convert.ToInt64(d["Minimo"] ?? 0));
            }).ToList();

            var prodBajo = await conn.ExecuteScalarAsync<long>(
                "SELECT COUNT(*) FROM Productos WHERE IsDeleted = 0 AND Stock <= Minimo;");
            var repBajo = await conn.ExecuteScalarAsync<long>(
                "SELECT COUNT(*) FROM Repuestos WHERE IsDeleted = 0 AND Stock <= Minimo;");

            var inventario = new DashboardInventario(
                ProductosBajoMinimo: (int)prodBajo,
                RepuestosBajoMinimo: (int)repBajo,
                Alertas: alertas);

            // ----------------- Recordatorios -----------------
            var recRaw = (await conn.QueryAsync(
                """
                SELECT Uuid, Fecha, Descripcion, Periodicidad, Tipo
                FROM Recordatorios
                WHERE IsDeleted = 0
                  AND Activo = 1
                  AND (PausadoHasta IS NULL OR PausadoHasta <= @hoy)
                  AND Fecha IS NOT NULL
                  AND Fecha BETWEEN @hoy AND @en7
                ORDER BY Fecha ASC
                LIMIT 8;
                """,
                new { hoy = hoyStr, en7 = en7Str })).ToList();

            var recProximos = recRaw.Select(r =>
            {
                var d = (IDictionary<string, object?>)r;
                return new RecordatorioResumenDto(
                    Uuid: (string)(d["Uuid"] ?? ""),
                    Fecha: d["Fecha"]?.ToString(),
                    Descripcion: d["Descripcion"]?.ToString(),
                    Periodicidad: d["Periodicidad"]?.ToString(),
                    Tipo: d["Tipo"]?.ToString());
            }).ToList();

            var recActivos = await conn.ExecuteScalarAsync<long>(
                "SELECT COUNT(*) FROM Recordatorios WHERE IsDeleted = 0 AND Activo = 1;");
            var rec7 = await conn.ExecuteScalarAsync<long>(
                """
                SELECT COUNT(*) FROM Recordatorios
                WHERE IsDeleted = 0 AND Activo = 1
                  AND Fecha IS NOT NULL AND Fecha BETWEEN @hoy AND @en7;
                """,
                new { hoy = hoyStr, en7 = en7Str });

            var recordatorios = new DashboardRecordatorios(
                Activos: (int)recActivos,
                Proximos7Dias: (int)rec7,
                Proximos: recProximos);

            return (mantenimientos, inventario, recordatorios);
        }, ct);

        // ----------------- PPCL del mes actual -----------------
        var agg = await _ppcl.GetMesAsync(mesActual, ct);
        var porTabla = agg.PorTabla.ToDictionary(kv => kv.Key, kv => kv.Value.Count);
        var ppcl = new DashboardPpcl(
            Mes: mesActual,
            TotalRegistros: porTabla.Values.Sum(),
            PorTabla: porTabla);

        return new DashboardDto(
            GeneradoUtc: DateTime.UtcNow.ToString("o"),
            Mantenimientos: mantenimientos,
            Inventario: inventario,
            Recordatorios: recordatorios,
            Ppcl: ppcl);
    }
}