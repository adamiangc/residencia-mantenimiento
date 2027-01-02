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

    private static readonly Color Corporate = Color.FromHex("#1E3A8A");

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
        return BuildTable(titulo,
            new[] { "Fecha prog.", "Descripción", "Ubicación", "Técnico", "Tipo", "Estado", "Urg." },
            new[] { 2.0f, 4.0f, 2.5f, 2.0f, 1.5f, 1.5f, 0.8f },
            list, withSignature: true);
    }

    // =========================================================
    // 2) PREVENTIVOS
    // =========================================================
    public async Task<byte[]> PreventivosAsync(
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
              AND m.Tipo = 'Preventivo'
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
                dict["Estado"]?.ToString() ?? "",
                urgente ? "SÍ" : ""
            };
        }).ToList();

        var titulo = $"Mantenimientos preventivos — {inicio ?? "inicio"} a {fin ?? "hoy"}";
        return BuildTable(titulo,
            new[] { "Fecha prog.", "Descripción", "Ubicación", "Técnico", "Estado", "Urg." },
            new[] { 2.0f, 4.5f, 2.5f, 2.0f, 1.5f, 0.8f },
            list, withSignature: true);
    }

    // =========================================================
    // 3) INCIDENCIAS
    // =========================================================
    public async Task<byte[]> IncidenciasAsync(
        string? inicio, string? fin, CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = (await conn.QueryAsync(
            """
            SELECT m.Fecha, m.FechaProgramada, m.Descripcion,
                   IFNULL(u.Nombre, '(sin ubicación)') AS Ubicacion,
                   IFNULL(m.Tecnico, '') AS Tecnico,
                   m.Tipo, m.Estado, m.Urgente, IFNULL(m.MotivoRechazo, '') AS MotivoRechazo
            FROM Mantenimientos m
            LEFT JOIN Ubicaciones u ON u.Uuid = m.UbicacionUuid
            WHERE m.IsDeleted = 0
              AND (m.Tipo = 'Correctivo' OR m.Urgente = 1 OR m.MotivoRechazo IS NOT NULL)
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
                urgente ? "SÍ" : "",
                dict["MotivoRechazo"]?.ToString() ?? ""
            };
        }).ToList();

        var titulo = $"Incidencias — {inicio ?? "inicio"} a {fin ?? "hoy"}";
        return BuildTable(titulo,
            new[] { "Fecha prog.", "Descripción", "Ubicación", "Técnico", "Tipo", "Estado", "Urg.", "Motivo rechazo" },
            new[] { 1.8f, 3.5f, 2.0f, 1.6f, 1.3f, 1.3f, 0.7f, 2.8f },
            list, withSignature: true);
    }

    // =========================================================
    // 4) INVENTARIO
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

        return BuildTable("Inventario de repuestos y productos",
            new[] { "Tipo", "Código", "Descripción", "Stock", "Mínimo", "Estado" },
            new[] { 1.5f, 1.5f, 5.0f, 1.0f, 1.0f, 2.0f },
            list,
            rowHighlight: row => row[5] == "BAJO MÍNIMO",
            withSignature: false);
    }

    // =========================================================
    // 5) UBICACIONES
    // =========================================================
    public async Task<byte[]> UbicacionesAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = (await conn.QueryAsync(
            """
            SELECT Nombre, IFNULL(Planta, '') AS Planta,
                   IFNULL(Tipo, '') AS Tipo, IFNULL(Semaforo, '') AS Semaforo
            FROM Ubicaciones
            WHERE IsDeleted = 0
            ORDER BY Nombre;
            """)).ToList();

        var list = rows.Select(r =>
        {
            var dict = (IDictionary<string, object?>)r;
            return new[]
            {
                dict["Nombre"]?.ToString() ?? "",
                dict["Planta"]?.ToString() ?? "",
                dict["Tipo"]?.ToString() ?? "",
                dict["Semaforo"]?.ToString() ?? ""
            };
        }).ToList();

        return BuildTable("Listado de ubicaciones",
            new[] { "Nombre", "Planta", "Tipo", "Semáforo" },
            new[] { 5.0f, 1.5f, 2.0f, 1.5f },
            list,
            withSignature: false,
            landscape: false);
    }

    // =========================================================
    // 6) CONTACTOS
    // =========================================================
    public async Task<byte[]> ContactosAsync(CancellationToken ct = default)
    {
        using var conn = _db.CreateProConnection();
        var rows = (await conn.QueryAsync(
            """
            SELECT Nombre, IFNULL(Empresa, '') AS Empresa,
                   IFNULL(Telefono, '') AS Telefono,
                   IFNULL(Email, '') AS Email,
                   IFNULL(Notas, '') AS Notas
            FROM Contactos
            WHERE IsDeleted = 0
            ORDER BY Nombre;
            """)).ToList();

        var list = rows.Select(r =>
        {
            var dict = (IDictionary<string, object?>)r;
            return new[]
            {
                dict["Nombre"]?.ToString() ?? "",
                dict["Empresa"]?.ToString() ?? "",
                dict["Telefono"]?.ToString() ?? "",
                dict["Email"]?.ToString() ?? "",
                dict["Notas"]?.ToString() ?? ""
            };
        }).ToList();

        return BuildTable("Listado de contactos",
            new[] { "Nombre", "Empresa", "Teléfono", "Email", "Notas" },
            new[] { 2.5f, 2.0f, 1.5f, 2.0f, 3.0f },
            list,
            withSignature: false);
    }

    // =========================================================
    // 7) PPCL POR MES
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
                page.DefaultTextStyle(x => x.FontSize(9).FontFamily("Arial"));

                Header(page, $"PPCL — {mes}");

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
                                h.Cell().Background(Corporate).Padding(3).Text("Fecha").Bold().FontColor(Colors.White);
                                h.Cell().Background(Corporate).Padding(3).Text("Mes").Bold().FontColor(Colors.White);
                                h.Cell().Background(Corporate).Padding(3).Text("Estado").Bold().FontColor(Colors.White);
                                h.Cell().Background(Corporate).Padding(3).Text("Datos").Bold().FontColor(Colors.White);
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

                    SignatureBlock(col);
                });

                Footer(page);
            });
        }).GeneratePdf();
    }

    // =========================================================
    // 8) ESTADÍSTICAS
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
                page.DefaultTextStyle(x => x.FontSize(11).FontFamily("Arial"));

                Header(page, "Estadísticas generales");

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
    // Helpers comunes de diseño
    // =========================================================
    private static void Header(PageDescriptor page, string titulo)
    {
        page.Header().Column(col =>
        {
            col.Item().Text("Residencia Virgen de las Nieves")
                .FontSize(11).FontColor(Corporate).SemiBold();
            col.Item().Text(titulo).FontSize(16).SemiBold();
            col.Item().Text($"Generado: {DateTime.UtcNow:yyyy-MM-dd HH:mm} UTC")
                .FontSize(8).FontColor(Colors.Grey.Darken1);
            col.Item().PaddingTop(4).LineHorizontal(1).LineColor(Corporate);
        });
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

    private static void SignatureBlock(ColumnDescriptor col)
    {
        col.Item().PaddingTop(30).Row(row =>
        {
            row.RelativeItem().Column(c =>
            {
                c.Item().LineHorizontal(1).LineColor(Colors.Grey.Darken2);
                c.Item().PaddingTop(4).Text("Técnico responsable").FontSize(8);
                c.Item().Text("Fecha:").FontSize(8);
            });
            row.ConstantItem(30);
            row.RelativeItem().Column(c =>
            {
                c.Item().LineHorizontal(1).LineColor(Colors.Grey.Darken2);
                c.Item().PaddingTop(4).Text("Responsable de mantenimiento").FontSize(8);
                c.Item().Text("Fecha:").FontSize(8);
            });
        });
    }

    private static byte[] BuildTable(
        string titulo, string[] headers, float[] widths,
        List<string[]> rows,
        Func<string[], bool>? rowHighlight = null,
        bool withSignature = false,
        bool landscape = true)
    {
        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(landscape ? PageSizes.A4.Landscape() : PageSizes.A4);
                page.Margin(25);
                page.DefaultTextStyle(x => x.FontSize(9).FontFamily("Arial"));

                Header(page, titulo);

                page.Content().PaddingVertical(10).Column(col =>
                {
                    col.Item().Table(table =>
                    {
                        table.ColumnsDefinition(c =>
                        {
                            foreach (var w in widths) c.RelativeColumn(w);
                        });

                        table.Header(h =>
                        {
                            foreach (var hd in headers)
                                h.Cell().Background(Corporate).Padding(3)
                                    .Text(hd).Bold().FontColor(Colors.White);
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

                    if (withSignature)
                    {
                        SignatureBlock(col);
                    }
                });

                Footer(page);
            });
        }).GeneratePdf();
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