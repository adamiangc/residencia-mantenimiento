using Dapper;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;
using Residencia.Api.Data;
using Residencia.Api.DTOs.Ppcl;

namespace Residencia.Api.Reports;

public sealed class ReportService : IReportService
{
    private readonly IDatabaseService _db;
    private readonly IPpclRepository _ppcl;

    public ReportService(IDatabaseService db, IPpclRepository ppcl)
    {
        _db = db;
        _ppcl = ppcl;
    }

    // =========================================================
    // 1) MANTENIMIENTOS
    // =========================================================
    public async Task<byte[]> MantenimientosAsync(
     string? inicio, string? fin, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = (await conn.QueryAsync(
            """
        SELECT m.Fecha, m.FechaProgramada, m.Descripcion,
               IFNULL(u.Nombre, '(sin ubicación)') AS Ubicacion,
               IFNULL(m.Tecnico, '') AS Tecnico,
               m.Tipo, m.Estado, m.Urgente
        FROM Mantenimientos m
        LEFT JOIN Ubicaciones u ON u.Uuid = m.UbicacionUuid
        WHERE m.IsDeleted = 0
          AND (@inicio IS NULL OR m.FechaProgramada >= @inicio)
          AND (@fin IS NULL OR m.FechaProgramada <= @fin)
        ORDER BY m.FechaProgramada DESC, m.FechaCreacion DESC;
        """,
            new { inicio, fin })).ToList();

        var list = rows.Select(r =>
        {
            var dict = (IDictionary<string, object?>)r;
            var fechaProg = dict.TryGetValue("FechaProgramada", out var fp) && fp is not null
                ? fp.ToString()!
                : (dict.TryGetValue("Fecha", out var f) && f is not null ? f.ToString()! : "");
            var urgente = dict.TryGetValue("Urgente", out var u) && u is not null
                ? Convert.ToInt64(u) != 0
                : false;
            return new[]
            {
            fechaProg,
            dict["Descripcion"]?.ToString() ?? "",
            dict["Ubicacion"]?.ToString() ?? "",
            dict["Tecnico"]?.ToString() ?? "",
            dict["Tipo"]?.ToString() ?? "",
            dict["Estado"]?.ToString() ?? "",
            urgente ? "SÍ" : ""
            };
        }).ToList();

        var titulo = $"Mantenimientos — {inicio ?? "inicio"} a {fin ?? "hoy"}";

        return BuildSimpleTable(
            titulo,
            new[] { "Fecha prog.", "Descripción", "Ubicación", "Técnico", "Tipo", "Estado", "Urg." },
            new[] { 2.0f, 4.0f, 2.5f, 2.0f, 1.5f, 1.5f, 0.8f },
            list);
    }
    // =========================================================
    // 2) INVENTARIO
    // =========================================================
    public async Task<byte[]> InventarioAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = (await conn.QueryAsync(
            """
        SELECT 'Repuesto' AS Tipo, Codigo, Nombre AS Descripcion, Stock, Minimo
        FROM Repuestos WHERE IsDeleted = 0
        UNION ALL
        SELECT 'Producto', Codigo, Descripcion, Stock, Minimo
        FROM Productos WHERE IsDeleted = 0
        ORDER BY Tipo, Descripcion;
        """)).ToList();

        var list = rows.Select(r =>
        {
            var dict = (IDictionary<string, object?>)r;
            var stock = dict["Stock"] is null ? 0 : Convert.ToInt64(dict["Stock"]);
            var minimo = dict["Minimo"] is null ? 0 : Convert.ToInt64(dict["Minimo"]);
            return new[]
            {
            dict["Tipo"]?.ToString() ?? "",
            dict["Codigo"]?.ToString() ?? "",
            dict["Descripcion"]?.ToString() ?? "",
            stock.ToString(),
            minimo.ToString(),
            stock <= minimo ? "BAJO MÍNIMO" : "OK"
            };
        }).ToList();

        return BuildSimpleTable(
            "Inventario de repuestos y productos",
            new[] { "Tipo", "Código", "Descripción", "Stock", "Mínimo", "Estado" },
            new[] { 1.5f, 1.5f, 5.0f, 1.0f, 1.0f, 2.0f },
            list,
            rowHighlight: row => row[5] == "BAJO MÍNIMO");
    }
    // =========================================================
    // 3) PPCL POR MES
    // =========================================================
    public async Task<byte[]> PpclMesAsync(string mes, CancellationToken ct = default)
    {
        var agg = await _ppcl.GetMesAsync(mes, ct);

        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(PageSizes.A4);
                page.Margin(30);
                page.DefaultTextStyle(x => x.FontSize(9));

                page.Header().Column(col =>
                {
                    col.Item().Text($"PPCL — {mes}").FontSize(18).SemiBold();
                    col.Item().Text("Residencia Virgen de las Nieves · RD 487/2022 y RD 3/2023")
                        .FontSize(9).FontColor(Colors.Grey.Darken1);
                });

                page.Content().PaddingVertical(10).Column(col =>
                {
                    foreach (var tabla in agg.PorTabla)
                    {
                        col.Item().PaddingTop(10).Text(tabla.Key).FontSize(12).SemiBold();
                        if (tabla.Value.Count == 0)
                        {
                            col.Item().Text("(Sin registros)").Italic()
                                .FontColor(Colors.Grey.Medium);
                            continue;
                        }

                        col.Item().Table(table =>
                        {
                            table.ColumnsDefinition(c =>
                            {
                                c.RelativeColumn(2);
                                c.RelativeColumn(1);
                                c.RelativeColumn(2);
                                c.RelativeColumn(3);
                            });
                            table.Header(h =>
                            {
                                h.Cell().Background(Colors.Grey.Lighten2).Padding(3)
                                    .Text("Fecha").Bold();
                                h.Cell().Background(Colors.Grey.Lighten2).Padding(3)
                                    .Text("Mes").Bold();
                                h.Cell().Background(Colors.Grey.Lighten2).Padding(3)
                                    .Text("Estado").Bold();
                                h.Cell().Background(Colors.Grey.Lighten2).Padding(3)
                                    .Text("Datos").Bold();
                            });
                            foreach (var r in tabla.Value)
                            {
                                table.Cell().Padding(3).Text(Str(r.Datos, "Fecha"));
                                table.Cell().Padding(3).Text(Str(r.Datos, "Mes"));
                                table.Cell().Padding(3).Text(Str(r.Datos, "Estado"));
                                table.Cell().Padding(3).Text(ResumenDatos(r));
                            }
                        });
                    }
                });

                Footer(page);
            });
        }).GeneratePdf();
    }

    // =========================================================
    // 4) ESTADÍSTICAS
    // =========================================================
    public async Task<byte[]> EstadisticasAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();

        var totalMant = await conn.ExecuteScalarAsync<long>(
            "SELECT COUNT(*) FROM Mantenimientos WHERE IsDeleted = 0;");
        var porEstado = (await conn.QueryAsync<(string Estado, long Total)>(
            "SELECT Estado, COUNT(*) FROM Mantenimientos WHERE IsDeleted = 0 GROUP BY Estado ORDER BY 2 DESC;"))
            .ToList();
        var porTipo = (await conn.QueryAsync<(string Tipo, long Total)>(
            "SELECT Tipo, COUNT(*) FROM Mantenimientos WHERE IsDeleted = 0 GROUP BY Tipo;"))
            .ToList();
        var repuestosBajo = await conn.ExecuteScalarAsync<long>(
            "SELECT COUNT(*) FROM Repuestos WHERE IsDeleted = 0 AND Stock <= Minimo;");
        var productosBajo = await conn.ExecuteScalarAsync<long>(
            "SELECT COUNT(*) FROM Productos WHERE IsDeleted = 0 AND Stock <= Minimo;");
        var totalUbic = await conn.ExecuteScalarAsync<long>(
            "SELECT COUNT(*) FROM Ubicaciones WHERE IsDeleted = 0;");

        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(PageSizes.A4);
                page.Margin(30);
                page.DefaultTextStyle(x => x.FontSize(11));

                page.Header().Column(col =>
                {
                    col.Item().Text("Estadísticas generales").FontSize(18).SemiBold();
                    col.Item().Text($"Generado: {DateTime.UtcNow:yyyy-MM-dd HH:mm} UTC")
                        .FontSize(9).FontColor(Colors.Grey.Darken1);
                });

                page.Content().PaddingVertical(15).Column(col =>
                {
                    col.Spacing(10);

                    col.Item().Text($"Mantenimientos totales: {totalMant}").FontSize(13);
                    col.Item().Text($"Ubicaciones activas: {totalUbic}").FontSize(13);
                    col.Item().Text($"Repuestos bajo mínimo: {repuestosBajo}").FontSize(13);
                    col.Item().Text($"Productos bajo mínimo: {productosBajo}").FontSize(13);

                    col.Item().PaddingTop(15).Text("Mantenimientos por estado").FontSize(13).SemiBold();
                    col.Item().Table(t =>
                    {
                        t.ColumnsDefinition(c => { c.RelativeColumn(3); c.RelativeColumn(1); });
                        foreach (var (estado, total) in porEstado)
                        {
                            t.Cell().Padding(3).Text(estado);
                            t.Cell().Padding(3).AlignRight().Text(total.ToString());
                        }
                    });

                    col.Item().PaddingTop(15).Text("Mantenimientos por tipo").FontSize(13).SemiBold();
                    col.Item().Table(t =>
                    {
                        t.ColumnsDefinition(c => { c.RelativeColumn(3); c.RelativeColumn(1); });
                        foreach (var (tipo, total) in porTipo)
                        {
                            t.Cell().Padding(3).Text(tipo);
                            t.Cell().Padding(3).AlignRight().Text(total.ToString());
                        }
                    });
                });

                Footer(page);
            });
        }).GeneratePdf();
    }

    // =========================================================
    // Helpers
    // =========================================================
    private static byte[] BuildSimpleTable(
        string titulo, string[] headers, float[] widths,
        List<string[]> rows, Func<string[], bool>? rowHighlight = null)
    {
        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(PageSizes.A4.Landscape());
                page.Margin(25);
                page.DefaultTextStyle(x => x.FontSize(9));

                page.Header().Column(col =>
                {
                    col.Item().Text(titulo).FontSize(16).SemiBold();
                    col.Item().Text($"Generado: {DateTime.UtcNow:yyyy-MM-dd HH:mm} UTC")
                        .FontSize(8).FontColor(Colors.Grey.Darken1);
                });

                page.Content().PaddingVertical(10).Table(table =>
                {
                    table.ColumnsDefinition(c =>
                    {
                        foreach (var w in widths) c.RelativeColumn(w);
                    });

                    table.Header(h =>
                    {
                        foreach (var hd in headers)
                            h.Cell().Background(Colors.Grey.Lighten2).Padding(3)
                                .Text(hd).Bold();
                    });

                    foreach (var row in rows)
                    {
                        var destacar = rowHighlight?.Invoke(row) ?? false;
                        foreach (var cell in row)
                        {
                            var c = table.Cell().Padding(3);
                            if (destacar) c = c.Background(Colors.Red.Lighten4);
                            c.Text(cell);
                        }
                    }
                });

                Footer(page);
            });
        }).GeneratePdf();
    }

    private static void Footer(PageDescriptor page)
    {
        page.Footer().AlignCenter().Text(t =>
        {
            t.DefaultTextStyle(x => x.FontSize(8).FontColor(Colors.Grey.Medium));
            t.Span("Página ");
            t.CurrentPageNumber();
            t.Span(" de ");
            t.TotalPages();
        });
    }

    private static string Str(Dictionary<string, object?> d, string key)
        => d.TryGetValue(key, out var v) && v is not null ? v.ToString() ?? "" : "";

    private static string ResumenDatos(PpclRecordDto r)
    {
        var omitir = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        { "Fecha", "Mes", "Estado", "Firma", "Observaciones", "Medidas",
          "PuntoMuestreoUuid", "PuntoRevisado", "PuntosAbiertos", "Deposito" };
        var partes = new List<string>();
        foreach (var kv in r.Datos)
        {
            if (omitir.Contains(kv.Key) || kv.Value is null) continue;
            partes.Add($"{kv.Key}={kv.Value}");
        }
        return string.Join(", ", partes);
    }

}